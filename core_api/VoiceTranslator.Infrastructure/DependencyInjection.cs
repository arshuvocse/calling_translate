using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using VoiceTranslator.Application.Abstractions;
using VoiceTranslator.Application.Services;
using VoiceTranslator.Infrastructure.Ai;
using VoiceTranslator.Infrastructure.Persistence;
using VoiceTranslator.Infrastructure.Security;

namespace VoiceTranslator.Infrastructure;

public static class DependencyInjection
{
    public static IServiceCollection AddInfrastructure(this IServiceCollection services, IConfiguration configuration)
    {
        services.AddDbContext<ApplicationDbContext>(options =>
            options.UseSqlServer(configuration.GetConnectionString("DefaultConnection")));

        services.AddScoped<DatabaseInitializer>();
        services.AddScoped<IApplicationDbContext>(provider => provider.GetRequiredService<ApplicationDbContext>());
        services.AddScoped<ISqlDapperRepository, SqlDapperRepository>();

        // AI Provider Helper & Detector Implementations
        services.AddScoped<GoogleCloudAuthHelper>();
        services.AddScoped<VoicePreservationService>();
        services.AddScoped<VoiceActivityDetector>();
        services.AddScoped<AiUsageTrackingService>();
        services.AddScoped<RecommendationEngine>();

        // Gemini Live Real-Time Speech-to-Speech Engine
        services.AddScoped<GeminiLiveTranslationService>();
        services.AddScoped<IGeminiLiveTranslationService, GeminiLiveTranslationService>();

        // Google Cloud Services
        services.AddScoped<GoogleSpeechToTextService>();
        services.AddScoped<GoogleTranslationService>();
        services.AddScoped<GoogleTextToSpeechService>();

        // Legacy / Fallback AI Services
        services.AddScoped<OpenAiSpeechToTextService>();
        services.AddScoped<OpenAiTranslationService>();
        services.AddScoped<OpenAiTextToSpeechService>();
        services.AddScoped<MyMemoryTranslationService>();

        // Core Abstractions
        services.AddScoped<IVoicePreservationService, VoicePreservationService>();
        services.AddScoped<IVoiceActivityDetectionService, VoiceActivityDetector>();
        services.AddScoped<IAiUsageTrackingService, AiUsageTrackingService>();

        // Default Speech-to-Text, Translation & TTS Services
        services.AddScoped<ISpeechToTextService, GoogleSpeechToTextService>();
        services.AddScoped<ITranslationService, GoogleTranslationService>();
        services.AddScoped<ITextToSpeechService, GoogleTextToSpeechService>();

        services.AddScoped<IPasswordHasher, Pbkdf2PasswordHasher>();
        services.AddScoped<ITokenService, JwtTokenService>();
        services.AddSingleton<IUsernameValidator, UsernameValidator>();
        return services;
    }
}
