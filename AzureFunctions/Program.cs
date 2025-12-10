using Microsoft.Extensions.Hosting;
using Microsoft.Azure.Functions.Worker;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Configuration;
using EmailTokenAuth.Services;

var host = new HostBuilder()
    .ConfigureFunctionsWorkerDefaults()
    .ConfigureServices((context, services) =>
    {
        // Add configuration
        services.AddSingleton<IConfiguration>(provider =>
        {
            var config = new ConfigurationBuilder()
                .SetBasePath(context.HostingEnvironment.ContentRootPath)
                .AddJsonFile("notification-config.json", optional: true, reloadOnChange: true)
                .AddJsonFile("local.settings.json", optional: true, reloadOnChange: true)
                .AddEnvironmentVariables()
                .Build();
            return config;
        });

        // Add HttpClient for NotificationService
        services.AddHttpClient<NotificationService>();
        
        // Register NotificationService
        services.AddScoped<NotificationService>();
    })
    .Build();

host.Run();