namespace EmailTokenAuth.Models
{
    public class TokenRequest
    {
        public string Email { get; set; } = "";
        public string Id { get; set; } = ""; // Kunden-/Tenant-ID
        public string EntraGroupId { get; set; } = ""; // Entra-Gruppenid
        public int? ExpirationHours { get; set; }
    }

    public class TokenResponse
    {
        public bool Success { get; set; }
        public string Message { get; set; } = "";
        public string Link { get; set; } = ""; // Kompletter Link statt einzelner Token
        public DateTime ExpiresAt { get; set; }
    }

    public class ValidateTokenRequest
    {
        public string Token { get; set; } = "";
    }

    public class ValidateEmailTokenRequest
    {
        public string Email { get; set; } = "";
        public string Token { get; set; } = "";
        public string EntraGroupId { get; set; } = ""; // Zur Speicherung, nicht zur Validierung
    }

    public class UserDataRequest
    {
        public string Email { get; set; } = "";
        public string Token { get; set; } = "";
        public string EntraGroupId { get; set; } = ""; // Zur Speicherung
        public string FirstName { get; set; } = "";
        public string LastName { get; set; } = "";
        public string Category { get; set; } = "";
        public string UserEmail { get; set; } = "";
    }

    public class ValidationResponse
    {
        public bool Success { get; set; }
        public string Message { get; set; } = "";
        public bool IsValidEmail { get; set; }
        public bool IsValidToken { get; set; }
        public string? UserData { get; set; }
    }

    public class UserDataResponse
    {
        public bool Success { get; set; }
        public string Message { get; set; } = "";
    }

    public class ValidateTokenResponse
    {
        public bool IsValid { get; set; }
        public string Message { get; set; } = "";
        public DateTime ExpiresAt { get; set; }
        public string Email { get; set; } = "";
        public string Id { get; set; } = "";
    }
}