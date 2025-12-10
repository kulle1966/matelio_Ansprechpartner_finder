using Azure.Data.Tables;
using EmailTokenAuth.Models;
using EmailTokenAuth.Services;
using Microsoft.Azure.Functions.Worker;
using Microsoft.Azure.Functions.Worker.Http;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Logging;
using System.Net;
using System.Text.Json;
using System.Security.Cryptography;
using System.Text;

namespace EmailTokenAuth.Functions
{
    public class TokenFunctions
    {
        private readonly ILogger<TokenFunctions> _logger;
        private readonly IConfiguration _configuration;
        private readonly NotificationService _notificationService;
        private readonly string _tableName = "EmailTokens";
        private readonly string _userDataTableName = "UserData";
        
        // In-Memory Storage für lokale Entwicklung
        private static readonly Dictionary<string, TokenEntity> _inMemoryTokens = new();
        private static readonly Dictionary<string, UserDataEntity> _inMemoryUserData = new();

        public TokenFunctions(ILogger<TokenFunctions> logger, IConfiguration configuration, NotificationService notificationService)
        {
            _logger = logger;
            _configuration = configuration;
            _notificationService = notificationService;
        }

        [Function("GenerateToken")]
        public async Task<HttpResponseData> GenerateToken(
            [HttpTrigger(AuthorizationLevel.Anonymous, "post", "options", Route = "token/generate")] HttpRequestData req)
        {
            // Handle CORS preflight requests
            if (req.Method.Equals("OPTIONS", StringComparison.OrdinalIgnoreCase))
            {
                var optionsResponse = req.CreateResponse(HttpStatusCode.OK);
                optionsResponse.Headers.Add("Access-Control-Allow-Origin", "*");
                optionsResponse.Headers.Add("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS");
                optionsResponse.Headers.Add("Access-Control-Allow-Headers", "Content-Type, Authorization, Accept, Origin, X-Requested-With");
                return optionsResponse;
            }

            _logger.LogInformation("Token generation request received");

            try
            {
                // Parse request
                var requestBody = await new StreamReader(req.Body).ReadToEndAsync();
                var tokenRequest = JsonSerializer.Deserialize<TokenRequest>(requestBody, new JsonSerializerOptions
                {
                    PropertyNameCaseInsensitive = true
                });

                if (tokenRequest == null || string.IsNullOrWhiteSpace(tokenRequest.Email) || string.IsNullOrWhiteSpace(tokenRequest.Id))
                {
                    return await CreateErrorResponse(req, HttpStatusCode.BadRequest, "Email and Tenant-ID are required");
                }

                // Validate email format
                if (!IsValidEmail(tokenRequest.Email))
                {
                    return await CreateErrorResponse(req, HttpStatusCode.BadRequest, "Invalid email format");
                }

                // Generate secure token
                var token = GenerateSecureToken();
                var expirationHours = tokenRequest.ExpirationHours ?? 
                                    int.Parse(_configuration["TokenExpirationHours"] ?? "24");

                // Create token entity with Tenant-ID und EntraGroupId
                var tokenEntity = new TokenEntity(tokenRequest.Email, tokenRequest.Id, tokenRequest.EntraGroupId, token, expirationHours);

                // Store token in-memory für lokale Entwicklung
                _inMemoryTokens[token] = tokenEntity;
                _logger.LogInformation($"Token stored in memory for local development - Email: {tokenRequest.Email}, Tenant-ID: {tokenRequest.Id}");

                // Generate authentication URL (konfigurierbare Base-URL + Token)
                var baseUrl = _configuration["AuthBaseUrl"] ?? "https://ihre-domain.com/auth";
                var authLink = $"{baseUrl}?token={token}";

                var response = new TokenResponse
                {
                    Success = true,
                    Message = "Token generated successfully",
                    Link = authLink, // Kompletter Link zurückgeben
                    ExpiresAt = tokenEntity.ExpiresAt
                };

                _logger.LogInformation($"Token generated for email: {tokenRequest.Email}");

                return await CreateSuccessResponse(req, response);
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error generating token");
                return await CreateErrorResponse(req, HttpStatusCode.InternalServerError, "Internal server error");
            }
        }

        [Function("ValidateToken")]
        public async Task<HttpResponseData> ValidateToken(
            [HttpTrigger(AuthorizationLevel.Anonymous, "post", "options", Route = "token/validate")] HttpRequestData req)
        {
            // Handle CORS preflight requests
            if (req.Method.Equals("OPTIONS", StringComparison.OrdinalIgnoreCase))
            {
                var optionsResponse = req.CreateResponse(HttpStatusCode.OK);
                optionsResponse.Headers.Add("Access-Control-Allow-Origin", "*");
                optionsResponse.Headers.Add("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS");
                optionsResponse.Headers.Add("Access-Control-Allow-Headers", "Content-Type, Authorization, Accept, Origin, X-Requested-With");
                return optionsResponse;
            }

            _logger.LogInformation("Token validation request received");

            try
            {
                // Parse request
                var requestBody = await new StreamReader(req.Body).ReadToEndAsync();
                var validateRequest = JsonSerializer.Deserialize<ValidateTokenRequest>(requestBody, new JsonSerializerOptions
                {
                    PropertyNameCaseInsensitive = true
                });

                if (validateRequest == null || string.IsNullOrWhiteSpace(validateRequest.Token))
                {
                    return await CreateErrorResponse(req, HttpStatusCode.BadRequest, "Token is required");
                }

                // Find token in-memory storage (nur Token wird validiert)
                TokenEntity? foundToken = null;
                
                if (_inMemoryTokens.TryGetValue(validateRequest.Token, out var memoryToken))
                {
                    foundToken = memoryToken;
                }

                if (foundToken == null)
                {
                    return await CreateErrorResponse(req, HttpStatusCode.Unauthorized, "Invalid token or email");
                }

                // Check if token is valid
                if (!foundToken.IsValid)
                {
                    var message = foundToken.IsExpired ? "Token has expired" : "Token has already been used";
                    return await CreateErrorResponse(req, HttpStatusCode.Unauthorized, message);
                }

                // Mark token as used (optional - remove if you want reusable tokens)
                foundToken.IsUsed = true;
                // Für in-memory storage ist kein Update nötig, da es schon eine Referenz ist

                var response = new ValidateTokenResponse
                {
                    IsValid = true,
                    Message = "Token is valid",
                    ExpiresAt = foundToken.ExpiresAt,
                    Email = foundToken.Email,
                    Id = foundToken.Id
                };

                _logger.LogInformation($"Token validated successfully for email: {foundToken.Email}, ID: {foundToken.Id}");

                return await CreateSuccessResponse(req, response);
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error validating token");
                return await CreateErrorResponse(req, HttpStatusCode.InternalServerError, "Internal server error");
            }
        }

        private static string GenerateSecureToken()
        {
            using var rng = RandomNumberGenerator.Create();
            var bytes = new byte[32];
            rng.GetBytes(bytes);
            return Convert.ToBase64String(bytes).Replace("+", "-").Replace("/", "_").Replace("=", "");
        }

        private static bool IsValidEmail(string email)
        {
            try
            {
                var addr = new System.Net.Mail.MailAddress(email);
                return addr.Address == email;
            }
            catch
            {
                return false;
            }
        }

        private async Task<HttpResponseData> CreateSuccessResponse<T>(HttpRequestData req, T data)
        {
            var response = req.CreateResponse(HttpStatusCode.OK);
            response.Headers.Add("Content-Type", "application/json");
            
            // CORS Headers hinzufügen
            response.Headers.Add("Access-Control-Allow-Origin", "*");
            response.Headers.Add("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS");
            response.Headers.Add("Access-Control-Allow-Headers", "Content-Type, Authorization, Accept, Origin, X-Requested-With");
            
            await response.WriteStringAsync(JsonSerializer.Serialize(data, new JsonSerializerOptions
            {
                PropertyNamingPolicy = JsonNamingPolicy.CamelCase
            }));
            return response;
        }

        private async Task<HttpResponseData> CreateErrorResponse(HttpRequestData req, HttpStatusCode statusCode, string message)
        {
            var response = req.CreateResponse(statusCode);
            response.Headers.Add("Content-Type", "application/json");
            
            // CORS Headers hinzufügen
            response.Headers.Add("Access-Control-Allow-Origin", "*");
            response.Headers.Add("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS");
            response.Headers.Add("Access-Control-Allow-Headers", "Content-Type, Authorization, Accept, Origin, X-Requested-With");
            await response.WriteStringAsync(JsonSerializer.Serialize(new { error = message }, new JsonSerializerOptions
            {
                PropertyNamingPolicy = JsonNamingPolicy.CamelCase
            }));
            return response;
        }

        [Function("ValidateEmailToken")]
        public async Task<HttpResponseData> ValidateEmailToken(
            [HttpTrigger(AuthorizationLevel.Anonymous, "post", "options", Route = "token/validate-email")] HttpRequestData req)
        {
            // Handle CORS preflight requests
            if (req.Method.Equals("OPTIONS", StringComparison.OrdinalIgnoreCase))
            {
                var optionsResponse = req.CreateResponse(HttpStatusCode.OK);
                optionsResponse.Headers.Add("Access-Control-Allow-Origin", "*");
                optionsResponse.Headers.Add("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS");
                optionsResponse.Headers.Add("Access-Control-Allow-Headers", "Content-Type, Authorization, Accept, Origin, X-Requested-With");
                return optionsResponse;
            }

            try
            {
                var requestBody = await new StreamReader(req.Body).ReadToEndAsync();
                var validateRequest = JsonSerializer.Deserialize<ValidateEmailTokenRequest>(requestBody, new JsonSerializerOptions
                {
                    PropertyNameCaseInsensitive = true
                });

                if (validateRequest == null || string.IsNullOrEmpty(validateRequest.Email) || string.IsNullOrEmpty(validateRequest.Token))
                {
                    return await CreateErrorResponse(req, HttpStatusCode.BadRequest, "Email and token are required");
                }

                // Suche Token in-memory storage
                var tokenEntity = _inMemoryTokens.Values.FirstOrDefault(t => 
                    t.Email.Equals(validateRequest.Email, StringComparison.OrdinalIgnoreCase) && 
                    t.Token == validateRequest.Token);

                bool isValidEmail = tokenEntity != null;
                bool isValidToken = tokenEntity != null && tokenEntity.IsValid && tokenEntity.ExpiresAt > DateTime.UtcNow;

                var response = new ValidationResponse
                {
                    Success = isValidEmail && isValidToken,
                    IsValidEmail = isValidEmail,
                    IsValidToken = isValidToken,
                    Message = isValidEmail && isValidToken ? "Email and token are valid" : 
                             !isValidEmail ? "Email not found" : "Token is invalid or expired"
                };

                _logger.LogInformation($"Email+Token validation - Email: {validateRequest.Email}, Valid: {response.Success}");

                return await CreateSuccessResponse(req, response);
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error validating email and token");
                return await CreateErrorResponse(req, HttpStatusCode.InternalServerError, "Internal server error");
            }
        }

        [Function("SaveUserData")]
        public async Task<HttpResponseData> SaveUserData(
            [HttpTrigger(AuthorizationLevel.Anonymous, "post", "options", Route = "user/save")] HttpRequestData req)
        {
            // Handle CORS preflight requests
            if (req.Method.Equals("OPTIONS", StringComparison.OrdinalIgnoreCase))
            {
                var optionsResponse = req.CreateResponse(HttpStatusCode.OK);
                optionsResponse.Headers.Add("Access-Control-Allow-Origin", "*");
                optionsResponse.Headers.Add("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS");
                optionsResponse.Headers.Add("Access-Control-Allow-Headers", "Content-Type, Authorization, Accept, Origin, X-Requested-With");
                return optionsResponse;
            }

            try
            {
                var requestBody = await new StreamReader(req.Body).ReadToEndAsync();
                var userDataRequest = JsonSerializer.Deserialize<UserDataRequest>(requestBody, new JsonSerializerOptions
                {
                    PropertyNameCaseInsensitive = true
                });

                if (userDataRequest == null)
                {
                    return await CreateErrorResponse(req, HttpStatusCode.BadRequest, "Invalid request data");
                }

                // Validiere erforderliche Felder (EntraGroupId ist optional für Speicherung)
                if (string.IsNullOrEmpty(userDataRequest.Email) || string.IsNullOrEmpty(userDataRequest.Token) ||
                    string.IsNullOrEmpty(userDataRequest.FirstName) || string.IsNullOrEmpty(userDataRequest.LastName) ||
                    string.IsNullOrEmpty(userDataRequest.Category) || string.IsNullOrEmpty(userDataRequest.UserEmail))
                {
                    return await CreateErrorResponse(req, HttpStatusCode.BadRequest, "All fields are required");
                }

                // Validiere Email+Token zuerst
                var tokenEntity = _inMemoryTokens.Values.FirstOrDefault(t => 
                    t.Email.Equals(userDataRequest.Email, StringComparison.OrdinalIgnoreCase) && 
                    t.Token == userDataRequest.Token);

                if (tokenEntity == null || !tokenEntity.IsValid || tokenEntity.ExpiresAt <= DateTime.UtcNow)
                {
                    return await CreateErrorResponse(req, HttpStatusCode.Unauthorized, "Invalid or expired token");
                }

                // Speichere Benutzerdaten mit EntraGroupId
                var userDataEntity = new UserDataEntity(
                    userDataRequest.Email,
                    userDataRequest.Token,
                    userDataRequest.EntraGroupId,
                    userDataRequest.FirstName,
                    userDataRequest.LastName,
                    userDataRequest.Category,
                    userDataRequest.UserEmail);

                // Speicher in-memory für lokale Entwicklung
                var key = $"{userDataRequest.Email}_{DateTime.UtcNow:yyyyMMddHHmmss}";
                _inMemoryUserData[key] = userDataEntity;

                // Markiere Token als verwendet
                tokenEntity.IsUsed = true;
                tokenEntity.IsValid = false;

                _logger.LogInformation($"User data saved for email: {userDataRequest.Email}, Name: {userDataRequest.FirstName} {userDataRequest.LastName}");

                // Benachrichtige Kollegen-API über neuen Eintrag
                try
                {
                    var notificationData = new
                    {
                        TenantId = tokenEntity.Id, // Die Kunden-/Tenant-ID aus der Token-Generierung
                        Email = userDataRequest.Email,
                        FirstName = userDataRequest.FirstName,
                        LastName = userDataRequest.LastName,
                        Category = userDataRequest.Category,
                        UserEmail = userDataRequest.UserEmail,
                        EntraGroupId = userDataRequest.EntraGroupId,
                        CreatedAt = DateTime.UtcNow,
                        TableKey = key,
                        TokenId = tokenEntity.Token // Token für Referenz
                    };

                    var notificationSuccess = await _notificationService.NotifyNewEntryAsync(notificationData, "UserData");
                    
                    if (notificationSuccess)
                    {
                        _logger.LogInformation($"Successfully notified colleague API about new user data entry - Tenant-ID: {tokenEntity.Id}, Email: {userDataRequest.Email}");
                    }
                    else
                    {
                        _logger.LogWarning($"Failed to notify colleague API about new user data entry - Tenant-ID: {tokenEntity.Id}, Email: {userDataRequest.Email}");
                    }
                }
                catch (Exception notificationEx)
                {
                    // Notification failure should not block the main operation
                    _logger.LogError(notificationEx, $"Exception while notifying colleague API for user: {userDataRequest.Email}, Tenant-ID: {tokenEntity.Id}");
                }

                var response = new UserDataResponse
                {
                    Success = true,
                    Message = "User data saved successfully"
                };

                return await CreateSuccessResponse(req, response);
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error saving user data");
                return await CreateErrorResponse(req, HttpStatusCode.InternalServerError, "Internal server error");
            }
        }

        [Function("TestNotification")]
        public async Task<HttpResponseData> TestNotification(
            [HttpTrigger(AuthorizationLevel.Anonymous, "post", "get", Route = "test/notification")] HttpRequestData req)
        {
            _logger.LogInformation("Testing notification configuration");

            if (req.Method.Equals("OPTIONS", StringComparison.OrdinalIgnoreCase))
            {
                var optionsResponse = req.CreateResponse(HttpStatusCode.OK);
                optionsResponse.Headers.Add("Access-Control-Allow-Origin", "*");
                optionsResponse.Headers.Add("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS");
                optionsResponse.Headers.Add("Access-Control-Allow-Headers", "Content-Type, Authorization, Accept, Origin, X-Requested-With");
                return optionsResponse;
            }

            try
            {
                var testData = new
                {
                    TestMessage = "This is a test notification",
                    Timestamp = DateTime.UtcNow,
                    Source = "TestNotification"
                };

                var success = await _notificationService.NotifyNewEntryAsync(testData, "Test");
                
                var response = new
                {
                    Success = success,
                    Message = success ? "Test notification sent successfully" : "Test notification failed",
                    Configuration = _notificationService.GetConfiguration(),
                    IsEnabled = _notificationService.IsEnabled
                };

                return await CreateSuccessResponse(req, response);
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error testing notification");
                return await CreateErrorResponse(req, HttpStatusCode.InternalServerError, $"Test failed: {ex.Message}");
            }
        }
    }
}
