using Azure.Data.Tables;
using System.ComponentModel.DataAnnotations;

namespace EmailTokenAuth.Models
{
    public class UserDataEntity : ITableEntity
    {
        public string PartitionKey { get; set; } = "UserData";
        public string RowKey { get; set; } = ""; // Email als RowKey
        public DateTimeOffset? Timestamp { get; set; }
        public Azure.ETag ETag { get; set; }

        [Required]
        public string Email { get; set; } = ""; // Original-Email aus Token
        
        [Required]
        public string Token { get; set; } = ""; // Verwendeter Token
        
        [Required]
        public string EntraGroupId { get; set; } = ""; // Entra-Gruppenid
        
        [Required]
        public string FirstName { get; set; } = "";
        
        [Required]
        public string LastName { get; set; } = "";
        
        [Required]
        public string Category { get; set; } = "";
        
        [Required]
        public string UserEmail { get; set; } = ""; // Benutzer-Email
        
        public DateTime CreatedAt { get; set; }
        
        public DateTime LastModified { get; set; }

        public UserDataEntity()
        {
            CreatedAt = DateTime.UtcNow;
            LastModified = DateTime.UtcNow;
        }

        public UserDataEntity(string email, string token, string entraGroupId, string firstName, string lastName, string category, string userEmail)
        {
            Email = email;
            Token = token;
            EntraGroupId = entraGroupId;
            FirstName = firstName;
            LastName = lastName;
            Category = category;
            UserEmail = userEmail;
            RowKey = $"{email}_{DateTime.UtcNow:yyyyMMddHHmmss}";
            CreatedAt = DateTime.UtcNow;
            LastModified = DateTime.UtcNow;
        }
    }
}