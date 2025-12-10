using System.Text;
using System.Text.Json;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Configuration;

namespace EmailTokenAuth.Services
{
    public class NotificationService
    {
        private readonly HttpClient _httpClient;
        private readonly ILogger<NotificationService> _logger;
        private readonly IConfiguration _configuration;
        private readonly bool _isEnabled;
        private readonly string _baseUrl;
        private readonly string _apiKey;
        private readonly string _headerName;
        private readonly int _timeout;
        private readonly int _retryAttempts;
        private readonly int _retryDelay;

        public NotificationService(HttpClient httpClient, ILogger<NotificationService> logger, IConfiguration configuration)
        {
            _httpClient = httpClient;
            _logger = logger;
            _configuration = configuration;

            // Load configuration
            _isEnabled = _configuration.GetValue<bool>("NotificationApi:Enabled", false);
            _baseUrl = _configuration.GetValue<string>("NotificationApi:BaseUrl", "") ?? "";
            _apiKey = _configuration.GetValue<string>("NotificationApi:Authentication:ApiKey", "") ?? "";
            _headerName = _configuration.GetValue<string>("NotificationApi:Authentication:HeaderName", "X-API-Key") ?? "X-API-Key";
            _timeout = _configuration.GetValue<int>("NotificationApi:Timeout", 10000);
            _retryAttempts = _configuration.GetValue<int>("NotificationApi:RetryAttempts", 3);
            _retryDelay = _configuration.GetValue<int>("NotificationApi:RetryDelay", 1000);

            // Configure HttpClient
            _httpClient.Timeout = TimeSpan.FromMilliseconds(_timeout);
            
            if (!string.IsNullOrEmpty(_apiKey))
            {
                _httpClient.DefaultRequestHeaders.Add(_headerName, _apiKey);
            }
        }

        public async Task<bool> NotifyNewEntryAsync(object entryData, string entryType = "UserData")
        {
            if (!_isEnabled)
            {
                _logger.LogInformation("Notification API is disabled. Skipping notification.");
                return true;
            }

            if (string.IsNullOrEmpty(_baseUrl))
            {
                _logger.LogWarning("Notification API BaseUrl is not configured. Skipping notification.");
                return false;
            }

            var endpoint = _configuration.GetValue<string>("NotificationApi:Endpoints:NewEntry", "/api/notifications/new-entry");
            var url = $"{_baseUrl.TrimEnd('/')}{endpoint}";

            var payload = new
            {
                Timestamp = DateTime.UtcNow,
                EntryType = entryType,
                Data = entryData,
                Source = "EmailTokenAuth"
            };

            return await SendNotificationWithRetryAsync(url, payload, "NotifyNewEntry");
        }

        public async Task<bool> NotifyUpdateEntryAsync(object entryData, string entryType = "UserData")
        {
            if (!_isEnabled)
            {
                _logger.LogInformation("Notification API is disabled. Skipping notification.");
                return true;
            }

            if (string.IsNullOrEmpty(_baseUrl))
            {
                _logger.LogWarning("Notification API BaseUrl is not configured. Skipping notification.");
                return false;
            }

            var endpoint = _configuration.GetValue<string>("NotificationApi:Endpoints:UpdateEntry", "/api/notifications/update-entry");
            var url = $"{_baseUrl.TrimEnd('/')}{endpoint}";

            var payload = new
            {
                Timestamp = DateTime.UtcNow,
                EntryType = entryType,
                Data = entryData,
                Source = "EmailTokenAuth"
            };

            return await SendNotificationWithRetryAsync(url, payload, "NotifyUpdateEntry");
        }

        private async Task<bool> SendNotificationWithRetryAsync(string url, object payload, string operation)
        {
            var jsonContent = JsonSerializer.Serialize(payload, new JsonSerializerOptions
            {
                PropertyNamingPolicy = JsonNamingPolicy.CamelCase
            });

            for (int attempt = 1; attempt <= _retryAttempts; attempt++)
            {
                try
                {
                    _logger.LogInformation($"{operation} - Attempt {attempt}/{_retryAttempts} - Sending notification to: {url}");

                    var content = new StringContent(jsonContent, Encoding.UTF8, "application/json");
                    var response = await _httpClient.PostAsync(url, content);

                    if (response.IsSuccessStatusCode)
                    {
                        var responseContent = await response.Content.ReadAsStringAsync();
                        _logger.LogInformation($"{operation} - Success: {response.StatusCode} - Response: {responseContent}");
                        return true;
                    }
                    else
                    {
                        var errorContent = await response.Content.ReadAsStringAsync();
                        _logger.LogWarning($"{operation} - Failed: {response.StatusCode} - Error: {errorContent}");
                        
                        // Don't retry on client errors (4xx)
                        if ((int)response.StatusCode >= 400 && (int)response.StatusCode < 500)
                        {
                            _logger.LogError($"{operation} - Client error, not retrying: {response.StatusCode}");
                            return false;
                        }
                    }
                }
                catch (Exception ex)
                {
                    _logger.LogError(ex, $"{operation} - Exception on attempt {attempt}/{_retryAttempts}");
                }

                // Wait before retry (except on last attempt)
                if (attempt < _retryAttempts)
                {
                    await Task.Delay(_retryDelay);
                }
            }

            _logger.LogError($"{operation} - All {_retryAttempts} attempts failed");
            return false;
        }

        public bool IsEnabled => _isEnabled;
        
        public string GetConfiguration()
        {
            return JsonSerializer.Serialize(new
            {
                Enabled = _isEnabled,
                BaseUrl = _baseUrl,
                HasApiKey = !string.IsNullOrEmpty(_apiKey),
                Timeout = _timeout,
                RetryAttempts = _retryAttempts,
                RetryDelay = _retryDelay
            }, new JsonSerializerOptions { WriteIndented = true });
        }
    }
}