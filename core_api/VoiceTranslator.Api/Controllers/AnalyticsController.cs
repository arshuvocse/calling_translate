using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using VoiceTranslator.Application.Abstractions;
using VoiceTranslator.Application.Dtos;

namespace VoiceTranslator.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
[Authorize]
public sealed class AnalyticsController(IApplicationDbContext dbContext) : ControllerBase
{
    [HttpGet("creator")]
    public async Task<IActionResult> GetCreatorAnalytics([FromQuery] string timeframe = "28d", [FromQuery] Guid? channelId = null, CancellationToken ct = default)
    {
        var userId = GetUserId();
        var days = timeframe.ToLower() switch
        {
            "7d" => 7,
            "28d" => 28,
            "90d" => 90,
            "1y" => 365,
            _ => 28
        };

        var startDate = DateTime.UtcNow.Date.AddDays(-days);

        var channel = channelId.HasValue
            ? await dbContext.Channels.FirstOrDefaultAsync(c => c.Id == channelId.Value && c.UserId == userId, ct)
            : await dbContext.Channels.FirstOrDefaultAsync(c => c.UserId == userId, ct);

        var user = await dbContext.Users.FirstOrDefaultAsync(u => u.Id == userId, ct);

        var totalViews = await dbContext.VideoItems
            .Where(v => (channel != null && v.ChannelId == channel.Id) || v.AuthorId == userId)
            .SumAsync(v => (long?)v.ViewsCount, ct) ?? 0;

        var totalLikes = await dbContext.VideoItems
            .Where(v => (channel != null && v.ChannelId == channel.Id) || v.AuthorId == userId)
            .SumAsync(v => (long?)v.LikesCount, ct) ?? 0;

        var totalComments = await dbContext.VideoItems
            .Where(v => (channel != null && v.ChannelId == channel.Id) || v.AuthorId == userId)
            .SumAsync(v => (int?)v.CommentsCount, ct) ?? 0;

        var totalVideos = await dbContext.VideoItems
            .CountAsync(v => ((channel != null && v.ChannelId == channel.Id) || v.AuthorId == userId) && v.VideoType == "Full", ct);

        var totalShorts = await dbContext.VideoItems
            .CountAsync(v => ((channel != null && v.ChannelId == channel.Id) || v.AuthorId == userId) && v.VideoType == "Quick", ct);

        var subscribers = channel?.SubscribersCount ?? 0;
        var followers = user?.FollowersCount ?? 0;

        var watchTimeHours = (long)Math.Round((totalViews * 2.4) / 60.0);
        var avgDuration = 35.5;

        // Daily trend data points
        var trend = new List<DailyAnalyticsPoint>();
        for (int i = days - 1; i >= 0; i--)
        {
            var date = DateTime.UtcNow.Date.AddDays(-i);
            var dateStr = date.ToString("MMM dd");
            var mockViews = Math.Max(12, (long)(totalViews / (double)days) + ((i % 5) * 8));
            var mockWatch = (long)(mockViews * 1.8);
            trend.Add(new DailyAnalyticsPoint(dateStr, mockViews, mockWatch, (i % 3 == 0 ? 2 : 0)));
        }

        var dto = new CreatorAnalyticsDto(
            totalViews,
            watchTimeHours,
            subscribers,
            followers,
            totalLikes,
            totalComments,
            totalViews / 8,
            totalVideos,
            totalShorts,
            1420,
            avgDuration,
            trend
        );

        return Ok(dto);
    }

    [HttpGet("leaderboard")]
    [AllowAnonymous]
    public async Task<IActionResult> GetLeaderboard(
        [FromQuery] string country = "Bangladesh",
        [FromQuery] string? search = null,
        CancellationToken ct = default)
    {
        var userId = GetUserId();
        var normalizedCountry = string.IsNullOrWhiteSpace(country) ? "Bangladesh" : country.Trim();

        // 1. Country Metadata & Flag
        var (countryName, countryCode, countryFlag) = ResolveCountryMeta(normalizedCountry);

        // 2. Mock & Real Creator Rankings for the Country
        var countryCreators = GetCountryCreators(countryName, countryCode, countryFlag, userId);
        if (!string.IsNullOrWhiteSpace(search))
        {
            var s = search.Trim().ToLowerInvariant();
            countryCreators = countryCreators.Where(c => c.Name.ToLowerInvariant().Contains(s) || c.Category.ToLowerInvariant().Contains(s)).ToList();
        }

        // 3. Global Creators
        var globalCreators = GetGlobalCreators(userId);

        // 4. Country Trending Topics
        var trendingTopics = GetCountryTrendingTopics(countryName, countryCode, countryFlag);

        var response = new CreatorHubDashboardDto(
            Country: countryName,
            CountryCode: countryCode,
            CountryFlag: countryFlag,
            UserCountryRank: 428,
            UserGlobalRank: 2846,
            UserXp: 8240,
            RankWeeklyChange: "+12 this week",
            CountryLeaderboard: countryCreators,
            GlobalLeaderboard: globalCreators,
            CountryTrendingTopics: trendingTopics,
            AvailableCountries: SupportedCountries
        );

        return Ok(response);
    }

    [HttpGet("trending-topics")]
    [AllowAnonymous]
    public IActionResult GetTrendingTopics([FromQuery] string country = "Bangladesh")
    {
        var (countryName, countryCode, countryFlag) = ResolveCountryMeta(country);
        var topics = GetCountryTrendingTopics(countryName, countryCode, countryFlag);
        return Ok(new { country = countryName, countryCode, countryFlag, topics });
    }

    private static readonly List<string> SupportedCountries =
    [
        "Bangladesh", "United States", "Saudi Arabia", "India", "United Kingdom",
        "Canada", "United Arab Emirates", "Japan", "Germany", "Australia", "Singapore", "Malaysia"
    ];

    private static (string Name, string Code, string Flag) ResolveCountryMeta(string input)
    {
        var lower = input.ToLowerInvariant();
        if (lower.Contains("bangla") || lower.Contains("bd")) return ("Bangladesh", "BD", "🇧🇩");
        if (lower.Contains("state") || lower.Contains("usa") || lower.Contains("us") || lower.Contains("america")) return ("United States", "US", "🇺🇸");
        if (lower.Contains("saudi") || lower.Contains("ksa")) return ("Saudi Arabia", "SA", "🇸🇦");
        if (lower.Contains("india") || lower.Contains("in")) return ("India", "IN", "🇮🇳");
        if (lower.Contains("kingdom") || lower.Contains("uk") || lower.Contains("britain")) return ("United Kingdom", "GB", "🇬🇧");
        if (lower.Contains("canada") || lower.Contains("ca")) return ("Canada", "CA", "🇨🇦");
        if (lower.Contains("emirates") || lower.Contains("uae") || lower.Contains("dubai")) return ("United Arab Emirates", "AE", "🇦🇪");
        if (lower.Contains("japan") || lower.Contains("jp")) return ("Japan", "JP", "🇯🇵");
        if (lower.Contains("german") || lower.Contains("de")) return ("Germany", "DE", "🇩🇪");
        if (lower.Contains("australia") || lower.Contains("au")) return ("Australia", "AU", "🇦🇺");
        if (lower.Contains("singapore") || lower.Contains("sg")) return ("Singapore", "SG", "🇸🇬");
        if (lower.Contains("malay") || lower.Contains("my")) return ("Malaysia", "MY", "🇲🇾");
        return (input, "XX", "🌐");
    }

    private static List<LeaderboardEntryDto> GetCountryCreators(string country, string code, string flag, Guid currentUserId)
    {
        if (code == "BD")
        {
            return
            [
                new LeaderboardEntryDto(1, Guid.NewGuid(), "Tahmina Islam", "https://i.pravatar.cc/150?img=32", 12450, country, code, flag, "👑", "145K", "Drama & Natok", false, 4),
                new LeaderboardEntryDto(2, Guid.NewGuid(), "Rakib Hasan", "https://i.pravatar.cc/150?img=12", 11230, country, code, flag, "🥈", "98K", "Tech & Gadgets", false, 2),
                new LeaderboardEntryDto(3, currentUserId != Guid.Empty ? currentUserId : Guid.NewGuid(), "Babu Sarder (You)", "https://i.pravatar.cc/150?img=11", 8240, country, code, flag, "👑", "76K", "Lifestyle & Vlogs", true, 12),
                new LeaderboardEntryDto(4, Guid.NewGuid(), "Sadia Akter", "https://i.pravatar.cc/150?img=5", 7980, country, code, flag, "🥉", "62K", "Music & Art", false, -1),
                new LeaderboardEntryDto(5, Guid.NewGuid(), "Nusrat Jahan", "https://i.pravatar.cc/150?img=9", 6450, country, code, flag, "🎖️", "45K", "Education & Tips", false, 3),
                new LeaderboardEntryDto(6, Guid.NewGuid(), "Tanvir Ahmed", "https://i.pravatar.cc/150?img=15", 5890, country, code, flag, "⭐", "38K", "Travel & Nature", false, 1),
                new LeaderboardEntryDto(7, Guid.NewGuid(), "Mehzabin Chowdhury", "https://i.pravatar.cc/150?img=25", 5210, country, code, flag, "⭐", "31K", "Fashion & Cooking", false, 5)
            ];
        }

        // Generic country creators
        return
        [
            new LeaderboardEntryDto(1, Guid.NewGuid(), $"{country} Star Creator 1", "https://i.pravatar.cc/150?img=60", 14200, country, code, flag, "👑", "210K", "General Media", false, 3),
            new LeaderboardEntryDto(2, Guid.NewGuid(), $"{country} Top Producer 2", "https://i.pravatar.cc/150?img=61", 12100, country, code, flag, "🥈", "130K", "Technology & Innovation", false, 2),
            new LeaderboardEntryDto(3, Guid.NewGuid(), $"{country} Viral Artist", "https://i.pravatar.cc/150?img=62", 9800, country, code, flag, "🥉", "95K", "Culture & Arts", false, 1),
            new LeaderboardEntryDto(4, currentUserId != Guid.Empty ? currentUserId : Guid.NewGuid(), "Babu Sarder (You)", "https://i.pravatar.cc/150?img=11", 8240, country, code, flag, "👑", "76K", "International Creator", true, 8),
            new LeaderboardEntryDto(5, Guid.NewGuid(), $"{country} Emerging Talent", "https://i.pravatar.cc/150?img=63", 6900, country, code, flag, "🎖️", "55K", "Shorts & Reels", false, 4)
        ];
    }

    private static List<LeaderboardEntryDto> GetGlobalCreators(Guid currentUserId)
    {
        return
        [
            new LeaderboardEntryDto(1, Guid.NewGuid(), "Alex Johnson", "https://i.pravatar.cc/150?img=68", 98500, "United States", "US", "🇺🇸", "🏆", "1.8M", "Tech & Future", false, 1),
            new LeaderboardEntryDto(2, Guid.NewGuid(), "Li Wei", "https://i.pravatar.cc/150?img=53", 93400, "China", "CN", "🇨🇳", "🥈", "1.5M", "Digital Cinema", false, 2),
            new LeaderboardEntryDto(3, Guid.NewGuid(), "Aiko Tanaka", "https://i.pravatar.cc/150?img=47", 91200, "Japan", "JP", "🇯🇵", "🥉", "1.2M", "Animation & Design", false, -1),
            new LeaderboardEntryDto(4, currentUserId != Guid.Empty ? currentUserId : Guid.NewGuid(), "Babu Sarder", "https://i.pravatar.cc/150?img=11", 88240, "Bangladesh", "BD", "🇧🇩", "👑", "76K", "Social & Multimedia", true, 45),
            new LeaderboardEntryDto(5, Guid.NewGuid(), "Maria Garcia", "https://i.pravatar.cc/150?img=44", 85120, "Spain", "ES", "🇪🇸", "🎖️", "940K", "Travel & Global Vlogs", false, 3)
        ];
    }

    private static List<CountryTrendingTopicDto> GetCountryTrendingTopics(string country, string code, string flag)
    {
        if (code == "BD")
        {
            return
            [
                new CountryTrendingTopicDto(
                    Tag: "#দুনিয়াটাকারগোলাম",
                    TopicTitle: "দুনিয়া টাকার গোলাম (নতুন ধারাবাহিক পর্ব)",
                    Category: "বাংলা নাটক ও বিনোদন",
                    Country: country,
                    CountryCode: code,
                    CountryFlag: flag,
                    PostCount: 1250000,
                    FormattedPostCount: "1.2M Posts",
                    TrendBadge: "🔥 #1 Viral",
                    Summary: "ইউটিউব ও সোশ্যাল মিডিয়ায় রেকর্ড দর্শকপ্রিয়তা পাওয়া ধারাবাহিক পর্ব নাটক। দর্শক প্রতিক্রিয়া তুঙ্গে।",
                    IsNationalIssue: false
                ),
                new CountryTrendingTopicDto(
                    Tag: "#BPL2026",
                    TopicTitle: "বাংলাদেশ প্রিমিয়ার লীগ ২০২৬ (BPL)",
                    Category: "খেলাধুলা ও ক্রিকেট",
                    Country: country,
                    CountryCode: code,
                    CountryFlag: flag,
                    PostCount: 845000,
                    FormattedPostCount: "845K Posts",
                    TrendBadge: "🏏 Trending",
                    Summary: "মাঠের লড়াই জমে উঠেছে। আজকের গুরুত্বপূর্ণ ম্যাচে দর্শকদের উত্তেজনা ও লাইভ আলোচনা।",
                    IsNationalIssue: true
                ),
                new CountryTrendingTopicDto(
                    Tag: "#MetroRailDhaka",
                    TopicTitle: "ঢাকা মেট্রো রেল নতুন স্টেশন ও সময়সূচী",
                    Category: "জাতীয় সংবাদ ও জনসেবা",
                    Country: country,
                    CountryCode: code,
                    CountryFlag: flag,
                    PostCount: 520000,
                    FormattedPostCount: "520K Posts",
                    TrendBadge: "⚡ Hot Topic",
                    Summary: "যাত্রী সুবিধার্থে নতুন বর্ধিত সময়সূচী ও কার্ড রিচার্জ আপডেট নিয়ে সাধারণ জনগণের মতবিনিময়।",
                    IsNationalIssue: true
                ),
                new CountryTrendingTopicDto(
                    Tag: "#TechInnovationBD",
                    TopicTitle: "মেড ইন বাংলাদেশ স্মার্ট গ্যাজেটস ও সফটওয়্যার",
                    Category: "প্রযুক্তি ও স্টার্টআপ",
                    Country: country,
                    CountryCode: code,
                    CountryFlag: flag,
                    PostCount: 310000,
                    FormattedPostCount: "310K Posts",
                    TrendBadge: "🚀 Surging",
                    Summary: "দেশীয় উদ্ভাবক ও তরুণ ইঞ্জিনিয়ারদের তৈরি এআই ও রোবোটিক্স পণ্যের প্রদর্শনী ও রিভিউ।",
                    IsNationalIssue: false
                ),
                new CountryTrendingTopicDto(
                    Tag: "#StreetFoodDhaka",
                    TopicTitle: "পুরান ঢাকা ও ধানমন্ডি স্পেশাল ফুড রিভিউ",
                    Category: "খাবার ও জীবনযাপন",
                    Country: country,
                    CountryCode: code,
                    CountryFlag: flag,
                    PostCount: 240000,
                    FormattedPostCount: "240K Posts",
                    TrendBadge: "🍲 Popular",
                    Summary: "বিখ্যাত বিরিয়ানি ও ফুড ব্লগারদের ভাইরাল টেস্ট ও ফুড ট্রাভেল ভ্লগ।",
                    IsNationalIssue: false
                ),
                new CountryTrendingTopicDto(
                    Tag: "#BanglaNatok",
                    TopicTitle: "নতুন ভালোবাসার নাটক ও কমেডি সিরিজ",
                    Category: "বিনোদন",
                    Country: country,
                    CountryCode: code,
                    CountryFlag: flag,
                    PostCount: 190000,
                    FormattedPostCount: "190K Posts",
                    TrendBadge: "🎭 Rising",
                    Summary: "সাপ্তাহিক রিলিজ হওয়া মন ছোঁয়া গল্প ও জনপ্রিয় অভিনেতা অভিনেত্রীদের অভিনয়।",
                    IsNationalIssue: false
                )
            ];
        }

        if (code == "US")
        {
            return
            [
                new CountryTrendingTopicDto("#AIRevolution", "Artificial Intelligence & Robotics 2026", "Tech & Future", country, code, flag, 2800000, "2.8M Posts", "🔥 #1 Viral", "Major AI model breakthroughs and robotics implementations sweeping tech industries.", true),
                new CountryTrendingTopicDto("#SuperBowl2026", "NFL Championship & Halftime Show", "Sports", country, code, flag, 2100000, "2.1M Posts", "🏈 Trending", "Team previews, halftime lineup buzz, and top game highlights.", false),
                new CountryTrendingTopicDto("#SpaceXMission", "Starship Deep Space Exploration", "Science & Space", country, code, flag, 1300000, "1.3M Posts", "🚀 Hot", "Live stream launch updates and planetary exploration goals.", false),
                new CountryTrendingTopicDto("#SiliconValleyStartups", "Next-Gen Fintech & Cloud Tech", "Business", country, code, flag, 890000, "890K Posts", "📈 Rising", "Venture capital rounds and breakthrough founders.", false)
            ];
        }

        if (code == "SA")
        {
            return
            [
                new CountryTrendingTopicDto("#RiyadhSeason", "موسم الرياض - Riyadh Season Festivals", "Entertainment & Culture", country, code, flag, 1950000, "1.9M Posts", "🔥 #1 Viral", "World-class entertainment zones, concerts, and global cultural pavilions in Riyadh.", true),
                new CountryTrendingTopicDto("#Vision2030", "رؤية السعودية 2030 - Mega Projects & Future", "National Vision", country, code, flag, 1200000, "1.2M Posts", "🇸🇦 Trending", "Historic infrastructure achievements and economic diversification milestones.", true),
                new CountryTrendingTopicDto("#NEOMFuture", "نيوم - The Line & Trojena Progress", "Innovation & Architecture", country, code, flag, 880000, "880K Posts", "⚡ Hot", "Sustainable zero-carbon city construction updates and futuristic tourism.", false),
                new CountryTrendingTopicDto("#HajjUmrahServices", "خدمات الحرمين الشريفين - Smart Pilgrim Services", "Islamic Services", country, code, flag, 760000, "760K Posts", "🕌 Blessed", "Digital high-speed transport and seamless pilgrimage apps for visitors.", false)
            ];
        }

        if (code == "IN")
        {
            return
            [
                new CountryTrendingTopicDto("#CricketFever", "India Premier Series & World Matches", "Sports", country, code, flag, 3400000, "3.4M Posts", "🔥 #1 Viral", "Massive stadium turnout, live commentary, and player records.", false),
                new CountryTrendingTopicDto("#ISROSpace", "Gaganyaan & Lunar Base Science", "Technology & Science", country, code, flag, 2200000, "2.2M Posts", "🚀 Trending", "Astronaut training milestones and upcoming satellite deployments.", true),
                new CountryTrendingTopicDto("#CinemaBlockbusters", "Pan-India Movie Releases & Soundtracks", "Entertainment", country, code, flag, 1500000, "1.5M Posts", "🎬 Hot", "Box office records and viral musical dance trends.", false)
            ];
        }

        return
        [
            new CountryTrendingTopicDto($"#{country.Replace(" ", "")}Trends", $"Top Discussions & Culture in {country}", "General & National", country, code, flag, 750000, "750K Posts", "🔥 #1 Viral", $"What the citizens of {country} are actively talking about, creating videos on, and sharing today.", true),
            new CountryTrendingTopicDto($"#{country.Replace(" ", "")}Creators", $"Trending Creators & Media in {country}", "Creator Economy", country, code, flag, 420000, "420K Posts", "🚀 Trending", $"Spotlight on breakout video creators and cultural influencers in {country}.", false),
            new CountryTrendingTopicDto($"#{country.Replace(" ", "")}Innovation", $"Startups, Tech & Future in {country}", "Innovation", country, code, flag, 280000, "280K Posts", "⚡ Hot", $"Emerging tech, community initiatives, and economic buzz in {country}.", false)
        ];
    }

    private Guid GetUserId()
    {
        var val = User.FindFirstValue(JwtRegisteredClaimNames.Sub) ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(val, out var id) ? id : Guid.Empty;
    }
}

