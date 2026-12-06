using System.Threading.RateLimiting;
using RockayCompanion.Core.Net;

namespace RockayCompanion.Relay;

public static class RelayApp
{
    /// <summary>Connects (negotiate and transport requests) per client IP and minute.</summary>
    public const int ConnectsPerMinute = 30;

    public static WebApplication Build(string[] args, int maxSessions = SessionRegistry.DefaultMaxSessions)
    {
        var builder = WebApplication.CreateBuilder(args);
        builder.Services.AddSingleton(new SessionRegistry(maxSessions));
        builder.Services.AddSignalR(o =>
        {
            // Careers travel as base64 inside JSON: allow MaxCareerBytes plus that overhead.
            o.MaximumReceiveMessageSize = RelayProtocol.MaxCareerBytes * 2;
            o.EnableDetailedErrors = false;
        });
        builder.Services.AddRateLimiter(o =>
        {
            o.RejectionStatusCode = StatusCodes.Status429TooManyRequests;
            o.AddPolicy("connect", http => RateLimitPartition.GetFixedWindowLimiter(
                http.Connection.RemoteIpAddress?.ToString() ?? "unknown",
                _ => new FixedWindowRateLimiterOptions { PermitLimit = ConnectsPerMinute, Window = TimeSpan.FromMinutes(1) }));
        });

        var app = builder.Build();
        app.UseRateLimiter();
        app.MapGet("/", (SessionRegistry s) => $"Rockay Together relay. Open sessions: {s.Count}.");
        app.MapHub<SessionHub>(RelayProtocol.HubPath).RequireRateLimiting("connect");
        return app;
    }
}
