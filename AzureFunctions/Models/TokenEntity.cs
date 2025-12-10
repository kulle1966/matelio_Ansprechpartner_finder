using Azure.Data.Tables;
using System.ComponentModel.DataAnnotations;

namespace EmailTokenAuth.Models
{
    public class TokenEntity : ITableEntity
    {
        public string PartitionKey { get; set; } = "TokenAuth";
        public string RowKey { get; set; } = "";
        public DateTimeOffset? Timestamp { get; set; }
        public Azure.ETag ETag { get; set; }

        [Required]
        public string Email { get; set; } = "";
        
        [Required]
        public string Id { get; set; } = ""; // Kunden-/Tenant-ID
        
        [Required]
        public string EntraGroupId { get; set; } = ""; // Entra-Gruppenid
        
        [Required]
        public string Token { get; set; } = "";
        
        public DateTime CreatedAt { get; set; }
        
        public DateTime ExpiresAt { get; set; }
        
        public bool IsValid { get; set; } = true; // Gültigkeitsstatus
        
        public bool IsUsed { get; set; } = false;
        
        public string? UserAgent { get; set; }
        
        public string? IpAddress { get; set; }

        public TokenEntity()
        {
            RowKey = Guid.NewGuid().ToString();
            CreatedAt = DateTime.UtcNow;
        }

        public TokenEntity(string email, string id, string entraGroupId, string token, int expirationHours = 24) : this()
        {
            Email = email;
            Id = id;
            EntraGroupId = entraGroupId;
            Token = token;
            ExpiresAt = DateTime.UtcNow.AddHours(expirationHours);
            IsValid = true;
        }

        public bool IsExpired => DateTime.UtcNow > ExpiresAt;
    }
}