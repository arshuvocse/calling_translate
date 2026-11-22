class DailyUsageBarModel {
  final String dateLabel;
  final String isoDate;
  final int minutes;
  final String formattedDuration;
  final bool isPeak;

  const DailyUsageBarModel({
    required this.dateLabel,
    required this.isoDate,
    required this.minutes,
    required this.formattedDuration,
    this.isPeak = false,
  });

  factory DailyUsageBarModel.fromJson(Map<String, dynamic> json) {
    return DailyUsageBarModel(
      dateLabel: json['dateLabel']?.toString() ?? '',
      isoDate: json['isoDate']?.toString() ?? '',
      minutes: (json['minutes'] as num?)?.toInt() ?? 0,
      formattedDuration: json['formattedDuration']?.toString() ?? '0m',
      isPeak: json['isPeak'] as bool? ?? false,
    );
  }
}

class TimeSpentSummaryModel {
  final int totalMinutes;
  final String formattedTotal;
  final int growthPercent;
  final int dailyAverageMinutes;
  final String formattedDailyAverage;
  final int todayMinutes;
  final int todayGrowthPercent;
  final List<double> todaySparkline;
  final int weekMinutes;
  final int weekGrowthPercent;
  final List<double> weekSparkline;
  final int monthMinutes;
  final int monthGrowthPercent;
  final List<double> monthSparkline;
  final int totalUsageMinutes;
  final String formattedTotalUsage;
  final List<double> totalSparkline;
  final List<DailyUsageBarModel> dailyBars;

  const TimeSpentSummaryModel({
    required this.totalMinutes,
    required this.formattedTotal,
    required this.growthPercent,
    required this.dailyAverageMinutes,
    required this.formattedDailyAverage,
    required this.todayMinutes,
    required this.todayGrowthPercent,
    required this.todaySparkline,
    required this.weekMinutes,
    required this.weekGrowthPercent,
    required this.weekSparkline,
    required this.monthMinutes,
    required this.monthGrowthPercent,
    required this.monthSparkline,
    required this.totalUsageMinutes,
    required this.formattedTotalUsage,
    required this.totalSparkline,
    required this.dailyBars,
  });

  static List<double> _parseSpark(dynamic raw) {
    if (raw is List) {
      final parsed = raw.map((e) => (e as num?)?.toDouble() ?? 0.3).toList();
      if (parsed.isNotEmpty) return parsed;
    }
    return const [0.3, 0.45, 0.4, 0.7, 0.62, 0.88, 0.95];
  }

  factory TimeSpentSummaryModel.fromJson(Map<String, dynamic> json) {
    return TimeSpentSummaryModel(
      totalMinutes: (json['totalMinutes'] as num?)?.toInt() ?? 0,
      formattedTotal: json['formattedTotal']?.toString() ?? '0m',
      growthPercent: (json['growthPercent'] as num?)?.toInt() ?? 0,
      dailyAverageMinutes: (json['dailyAverageMinutes'] as num?)?.toInt() ?? 0,
      formattedDailyAverage: json['formattedDailyAverage']?.toString() ?? '0m',
      todayMinutes: (json['todayMinutes'] as num?)?.toInt() ?? 0,
      todayGrowthPercent: (json['todayGrowthPercent'] as num?)?.toInt() ?? 0,
      todaySparkline: _parseSpark(json['todaySparkline']),
      weekMinutes: (json['weekMinutes'] as num?)?.toInt() ?? 0,
      weekGrowthPercent: (json['weekGrowthPercent'] as num?)?.toInt() ?? 0,
      weekSparkline: _parseSpark(json['weekSparkline']),
      monthMinutes: (json['monthMinutes'] as num?)?.toInt() ?? 0,
      monthGrowthPercent: (json['monthGrowthPercent'] as num?)?.toInt() ?? 0,
      monthSparkline: _parseSpark(json['monthSparkline']),
      totalUsageMinutes: (json['totalUsageMinutes'] as num?)?.toInt() ?? 0,
      formattedTotalUsage: json['formattedTotalUsage']?.toString() ?? '0m',
      totalSparkline: _parseSpark(json['totalSparkline']),
      dailyBars: (json['dailyBars'] as List<dynamic>?)
              ?.map((e) => DailyUsageBarModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }
}

class StarGiftActivityModel {
  final String id;
  final String senderName;
  final String sourceType;
  final int starsCount;
  final String? giftName;
  final String? giftIcon;
  final int giftCount;
  final double estimatedUsd;
  final DateTime createdAt;

  const StarGiftActivityModel({
    required this.id,
    required this.senderName,
    required this.sourceType,
    required this.starsCount,
    this.giftName,
    this.giftIcon,
    required this.giftCount,
    required this.estimatedUsd,
    required this.createdAt,
  });

  factory StarGiftActivityModel.fromJson(Map<String, dynamic> json) {
    return StarGiftActivityModel(
      id: json['id']?.toString() ?? '',
      senderName: json['senderName']?.toString() ?? 'Supporter',
      sourceType: json['sourceType']?.toString() ?? 'Live',
      starsCount: (json['starsCount'] as num?)?.toInt() ?? 0,
      giftName: json['giftName']?.toString(),
      giftIcon: json['giftIcon']?.toString(),
      giftCount: (json['giftCount'] as num?)?.toInt() ?? 0,
      estimatedUsd: (json['estimatedUsd'] as num?)?.toDouble() ?? 0.0,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

class StarsDashboardModel {
  final int totalStars;
  final int growthPercent;
  final double estimatedUsd;
  final int liveStars;
  final int commentStars;
  final int giftStars;
  final String levelName;
  final int levelCurrentProgress;
  final int levelTarget;
  final List<StarGiftActivityModel> recentTransactions;

  const StarsDashboardModel({
    required this.totalStars,
    required this.growthPercent,
    required this.estimatedUsd,
    required this.liveStars,
    required this.commentStars,
    required this.giftStars,
    required this.levelName,
    required this.levelCurrentProgress,
    required this.levelTarget,
    required this.recentTransactions,
  });

  factory StarsDashboardModel.fromJson(Map<String, dynamic> json) {
    return StarsDashboardModel(
      totalStars: (json['totalStars'] as num?)?.toInt() ?? 0,
      growthPercent: (json['growthPercent'] as num?)?.toInt() ?? 0,
      estimatedUsd: (json['estimatedUsd'] as num?)?.toDouble() ?? 0.0,
      liveStars: (json['liveStars'] as num?)?.toInt() ?? 0,
      commentStars: (json['commentStars'] as num?)?.toInt() ?? 0,
      giftStars: (json['giftStars'] as num?)?.toInt() ?? 0,
      levelName: json['levelName']?.toString() ?? 'Silver',
      levelCurrentProgress: (json['levelCurrentProgress'] as num?)?.toInt() ?? 0,
      levelTarget: (json['levelTarget'] as num?)?.toInt() ?? 1500,
      recentTransactions: (json['recentTransactions'] as List<dynamic>?)
              ?.map((e) => StarGiftActivityModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }
}

class RecentLiveSummaryItemModel {
  final String id;
  final String title;
  final String status;
  final int durationMinutes;
  final String formattedDuration;
  final int viewersCount;
  final int likesCount;
  final DateTime startedAt;

  const RecentLiveSummaryItemModel({
    required this.id,
    required this.title,
    required this.status,
    required this.durationMinutes,
    required this.formattedDuration,
    required this.viewersCount,
    required this.likesCount,
    required this.startedAt,
  });

  factory RecentLiveSummaryItemModel.fromJson(Map<String, dynamic> json) {
    return RecentLiveSummaryItemModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Live Broadcast',
      status: json['status']?.toString() ?? 'Ended',
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 0,
      formattedDuration: json['formattedDuration']?.toString() ?? '0m',
      viewersCount: (json['viewersCount'] as num?)?.toInt() ?? 0,
      likesCount: (json['likesCount'] as num?)?.toInt() ?? 0,
      startedAt: DateTime.tryParse(json['startedAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

class LiveSummaryModel {
  final int totalLiveMinutes;
  final String formattedTotalLiveTime;
  final int totalLives;
  final int todayLiveMinutes;
  final String formattedTodayLiveTime;
  final int peakViewers;
  final int totalLiveLikes;
  final List<RecentLiveSummaryItemModel> recentLives;

  const LiveSummaryModel({
    required this.totalLiveMinutes,
    required this.formattedTotalLiveTime,
    required this.totalLives,
    required this.todayLiveMinutes,
    required this.formattedTodayLiveTime,
    required this.peakViewers,
    required this.totalLiveLikes,
    required this.recentLives,
  });

  factory LiveSummaryModel.fromJson(Map<String, dynamic> json) {
    return LiveSummaryModel(
      totalLiveMinutes: (json['totalLiveMinutes'] as num?)?.toInt() ?? 0,
      formattedTotalLiveTime: json['formattedTotalLiveTime']?.toString() ?? '0m',
      totalLives: (json['totalLives'] as num?)?.toInt() ?? 0,
      todayLiveMinutes: (json['todayLiveMinutes'] as num?)?.toInt() ?? 0,
      formattedTodayLiveTime: json['formattedTodayLiveTime']?.toString() ?? '0m',
      peakViewers: (json['peakViewers'] as num?)?.toInt() ?? 0,
      totalLiveLikes: (json['totalLiveLikes'] as num?)?.toInt() ?? 0,
      recentLives: (json['recentLives'] as List<dynamic>?)
              ?.map((e) => RecentLiveSummaryItemModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }
}

class GiftBreakdownItemModel {
  final String giftName;
  final String giftIcon;
  final int totalCount;
  final int totalStars;
  final double estimatedUsd;

  const GiftBreakdownItemModel({
    required this.giftName,
    required this.giftIcon,
    required this.totalCount,
    required this.totalStars,
    required this.estimatedUsd,
  });

  factory GiftBreakdownItemModel.fromJson(Map<String, dynamic> json) {
    return GiftBreakdownItemModel(
      giftName: json['giftName']?.toString() ?? 'Gift',
      giftIcon: json['giftIcon']?.toString() ?? '🎁',
      totalCount: (json['totalCount'] as num?)?.toInt() ?? 0,
      totalStars: (json['totalStars'] as num?)?.toInt() ?? 0,
      estimatedUsd: (json['estimatedUsd'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class GiftsReceivedModel {
  final int totalGifts;
  final double estimatedEarningsUsd;
  final List<GiftBreakdownItemModel> topGiftTypes;
  final List<StarGiftActivityModel> recentGifts;

  const GiftsReceivedModel({
    required this.totalGifts,
    required this.estimatedEarningsUsd,
    required this.topGiftTypes,
    required this.recentGifts,
  });

  factory GiftsReceivedModel.fromJson(Map<String, dynamic> json) {
    return GiftsReceivedModel(
      totalGifts: (json['totalGifts'] as num?)?.toInt() ?? 0,
      estimatedEarningsUsd: (json['estimatedEarningsUsd'] as num?)?.toDouble() ?? 0.0,
      topGiftTypes: (json['topGiftTypes'] as List<dynamic>?)
              ?.map((e) => GiftBreakdownItemModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      recentGifts: (json['recentGifts'] as List<dynamic>?)
              ?.map((e) => StarGiftActivityModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }
}

class CreatorTopContentItemModel {
  final String id;
  final String title;
  final String videoType;
  final String thumbnailUrl;
  final int viewsCount;
  final int likesCount;
  final int commentsCount;
  final DateTime createdAt;

  const CreatorTopContentItemModel({
    required this.id,
    required this.title,
    required this.videoType,
    required this.thumbnailUrl,
    required this.viewsCount,
    required this.likesCount,
    required this.commentsCount,
    required this.createdAt,
  });

  factory CreatorTopContentItemModel.fromJson(Map<String, dynamic> json) {
    return CreatorTopContentItemModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Untitled Video',
      videoType: json['videoType']?.toString() ?? 'Full',
      thumbnailUrl: json['thumbnailUrl']?.toString() ?? '',
      viewsCount: (json['viewsCount'] as num?)?.toInt() ?? 0,
      likesCount: (json['likesCount'] as num?)?.toInt() ?? 0,
      commentsCount: (json['commentsCount'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

class ContentPerformanceSummaryModel {
  final int totalViews;
  final int totalLikes;
  final int totalComments;
  final int totalShares;
  final int totalVideos;
  final int totalShorts;
  final int subscribers;
  final int followers;
  final double averageWatchDurationSeconds;
  final List<CreatorTopContentItemModel> topContent;

  const ContentPerformanceSummaryModel({
    required this.totalViews,
    required this.totalLikes,
    required this.totalComments,
    required this.totalShares,
    required this.totalVideos,
    required this.totalShorts,
    required this.subscribers,
    required this.followers,
    required this.averageWatchDurationSeconds,
    required this.topContent,
  });

  factory ContentPerformanceSummaryModel.fromJson(Map<String, dynamic> json) {
    return ContentPerformanceSummaryModel(
      totalViews: (json['totalViews'] as num?)?.toInt() ?? 0,
      totalLikes: (json['totalLikes'] as num?)?.toInt() ?? 0,
      totalComments: (json['totalComments'] as num?)?.toInt() ?? 0,
      totalShares: (json['totalShares'] as num?)?.toInt() ?? 0,
      totalVideos: (json['totalVideos'] as num?)?.toInt() ?? 0,
      totalShorts: (json['totalShorts'] as num?)?.toInt() ?? 0,
      subscribers: (json['subscribers'] as num?)?.toInt() ?? 0,
      followers: (json['followers'] as num?)?.toInt() ?? 0,
      averageWatchDurationSeconds: (json['averageWatchDurationSeconds'] as num?)?.toDouble() ?? 0.0,
      topContent: (json['topContent'] as List<dynamic>?)
              ?.map((e) => CreatorTopContentItemModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }
}

class MonetizationSummaryModel {
  final double totalEstimatedEarningsUsd;
  final double availableWalletUsd;
  final double starsEarningsUsd;
  final double giftsEarningsUsd;

  const MonetizationSummaryModel({
    required this.totalEstimatedEarningsUsd,
    required this.availableWalletUsd,
    required this.starsEarningsUsd,
    required this.giftsEarningsUsd,
  });

  factory MonetizationSummaryModel.fromJson(Map<String, dynamic> json) {
    return MonetizationSummaryModel(
      totalEstimatedEarningsUsd: (json['totalEstimatedEarningsUsd'] as num?)?.toDouble() ?? 0.0,
      availableWalletUsd: (json['availableWalletUsd'] as num?)?.toDouble() ?? 0.0,
      starsEarningsUsd: (json['starsEarningsUsd'] as num?)?.toDouble() ?? 0.0,
      giftsEarningsUsd: (json['giftsEarningsUsd'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class SkayHighCreatorDashboardModel {
  final String timeframe;
  final String starsTimeframe;
  final int unreadNotificationsCount;
  final String motivationalTitle;
  final String motivationalSubtitle;
  final TimeSpentSummaryModel timeSpent;
  final StarsDashboardModel stars;
  final LiveSummaryModel liveSummary;
  final GiftsReceivedModel giftsReceived;
  final ContentPerformanceSummaryModel content;
  final MonetizationSummaryModel monetization;

  const SkayHighCreatorDashboardModel({
    required this.timeframe,
    required this.starsTimeframe,
    required this.unreadNotificationsCount,
    required this.motivationalTitle,
    required this.motivationalSubtitle,
    required this.timeSpent,
    required this.stars,
    required this.liveSummary,
    required this.giftsReceived,
    required this.content,
    required this.monetization,
  });

  factory SkayHighCreatorDashboardModel.fromJson(Map<String, dynamic> json) {
    return SkayHighCreatorDashboardModel(
      timeframe: json['timeframe']?.toString() ?? '28d',
      starsTimeframe: json['starsTimeframe']?.toString() ?? '28d',
      unreadNotificationsCount: (json['unreadNotificationsCount'] as num?)?.toInt() ?? 0,
      motivationalTitle: json['motivationalTitle']?.toString() ?? 'Keep Creating Amazing Content!',
      motivationalSubtitle: json['motivationalSubtitle']?.toString() ?? 'Your engagement is growing. You\'re doing great!',
      timeSpent: TimeSpentSummaryModel.fromJson((json['timeSpent'] as Map<String, dynamic>?) ?? {}),
      stars: StarsDashboardModel.fromJson((json['stars'] as Map<String, dynamic>?) ?? {}),
      liveSummary: LiveSummaryModel.fromJson((json['liveSummary'] as Map<String, dynamic>?) ?? {}),
      giftsReceived: GiftsReceivedModel.fromJson((json['giftsReceived'] as Map<String, dynamic>?) ?? {}),
      content: ContentPerformanceSummaryModel.fromJson((json['content'] as Map<String, dynamic>?) ?? {}),
      monetization: MonetizationSummaryModel.fromJson((json['monetization'] as Map<String, dynamic>?) ?? {}),
    );
  }

  /// Demo fallback used only when running in offline/demo mode.
  factory SkayHighCreatorDashboardModel.demo({
    String timeframe = '28d',
    String starsTimeframe = '28d',
  }) {
    final scale = timeframe == '7d'
        ? 0.25
        : timeframe == '90d'
            ? 2.9
            : timeframe == '1y'
                ? 11.4
                : 1.0;

    final starsScale = starsTimeframe == '7d'
        ? 0.28
        : starsTimeframe == '90d'
            ? 2.8
            : starsTimeframe == '1y'
                ? 10.5
                : 1.0;

    final sampleMins = [
      115, 92, 108, 128, 105, 118, 145,
      110, 134, 96, 124, 152, 118, 130,
      104, 122, 138, 112, 146, 200, 126,
    ];
    final labels = [
      'Oct 22', 'Oct 23', 'Oct 24', 'Oct 25', 'Oct 26', 'Oct 27', 'Oct 28',
      'Oct 29', 'Oct 30', 'Oct 31', 'Nov 01', 'Nov 02', 'Nov 03', 'Nov 04',
      'Nov 05', 'Nov 06', 'Nov 07', 'Nov 08', 'Nov 09', 'Nov 10', 'Nov 11',
    ];
    final bars = List<DailyUsageBarModel>.generate(sampleMins.length, (i) {
      final mins = i == 13 ? 200 : sampleMins[i];
      final h = mins ~/ 60;
      final m = mins % 60;
      return DailyUsageBarModel(
        dateLabel: labels[i],
        isoDate: '2026-11-${(i + 1).toString().padLeft(2, '0')}',
        minutes: mins,
        formattedDuration: h > 0 ? '${h}h ${m.toString().padLeft(2, '0')}m' : '${m}m',
        isPeak: i == 13,
      );
    });

    final totalMins = (3525 * scale).round();
    final totalH = totalMins ~/ 60;
    final totalM = totalMins % 60;
    final liveStars = (9500 * starsScale).round();
    final commentStars = (3350 * starsScale).round();
    final totalStars = liveStars + commentStars;
    final starsUsd = double.parse((totalStars * 0.005).toStringAsFixed(2));

    return SkayHighCreatorDashboardModel(
      timeframe: timeframe,
      starsTimeframe: starsTimeframe,
      unreadNotificationsCount: 3,
      motivationalTitle: 'Keep Creating Amazing Content!',
      motivationalSubtitle: 'Your engagement is growing. You\'re doing great!',
      timeSpent: TimeSpentSummaryModel(
        totalMinutes: totalMins,
        formattedTotal: '${totalH}h ${totalM.toString().padLeft(2, '0')}m',
        growthPercent: 12,
        dailyAverageMinutes: 125,
        formattedDailyAverage: '2h 05m',
        todayMinutes: 155,
        todayGrowthPercent: 18,
        todaySparkline: const [0.35, 0.5, 0.42, 0.65, 0.58, 0.85, 0.92],
        weekMinutes: 860,
        weekGrowthPercent: 21,
        weekSparkline: const [0.3, 0.48, 0.55, 0.6, 0.72, 0.8, 0.96],
        monthMinutes: 3525,
        monthGrowthPercent: 12,
        monthSparkline: const [0.25, 0.4, 0.35, 0.65, 0.55, 0.82, 0.9],
        totalUsageMinutes: 24738,
        formattedTotalUsage: '412h 18m',
        totalSparkline: const [0.2, 0.45, 0.65, 0.72, 0.84, 0.9, 1.0],
        dailyBars: bars,
      ),
      stars: StarsDashboardModel(
        totalStars: totalStars,
        growthPercent: 40,
        estimatedUsd: starsUsd,
        liveStars: liveStars,
        commentStars: commentStars,
        giftStars: 0,
        levelName: 'Silver',
        levelCurrentProgress: 1250,
        levelTarget: 1500,
        recentTransactions: [
          StarGiftActivityModel(
            id: 's1',
            senderName: 'Tahmina Islam',
            sourceType: 'Live',
            starsCount: 4500,
            giftCount: 0,
            estimatedUsd: 22.50,
            createdAt: DateTime.now().subtract(const Duration(hours: 3)),
          ),
          StarGiftActivityModel(
            id: 's2',
            senderName: 'Sadia Akter',
            sourceType: 'Comment',
            starsCount: 1850,
            giftCount: 0,
            estimatedUsd: 9.25,
            createdAt: DateTime.now().subtract(const Duration(days: 1)),
          ),
        ],
      ),
      liveSummary: LiveSummaryModel(
        totalLiveMinutes: 2550,
        formattedTotalLiveTime: '42h 30m',
        totalLives: 12,
        todayLiveMinutes: 80,
        formattedTodayLiveTime: '1h 20m',
        peakViewers: 1420,
        totalLiveLikes: 18400,
        recentLives: [
          RecentLiveSummaryItemModel(
            id: 'l1',
            title: 'AI Voice Translation Q&A Live',
            status: 'Ended',
            durationMinutes: 80,
            formattedDuration: '1h 20m',
            viewersCount: 1420,
            likesCount: 3840,
            startedAt: DateTime.now().subtract(const Duration(hours: 4)),
          ),
          RecentLiveSummaryItemModel(
            id: 'l2',
            title: 'Dhaka Creator Meetup Stream',
            status: 'Ended',
            durationMinutes: 135,
            formattedDuration: '2h 15m',
            viewersCount: 980,
            likesCount: 2410,
            startedAt: DateTime.now().subtract(const Duration(days: 3)),
          ),
        ],
      ),
      giftsReceived: GiftsReceivedModel(
        totalGifts: 8650,
        estimatedEarningsUsd: 43.25,
        topGiftTypes: const [
          GiftBreakdownItemModel(giftName: 'Diamond', giftIcon: '💎', totalCount: 3450, totalStars: 3450, estimatedUsd: 17.25),
          GiftBreakdownItemModel(giftName: 'Rocket', giftIcon: '🚀', totalCount: 3200, totalStars: 3200, estimatedUsd: 16.00),
          GiftBreakdownItemModel(giftName: 'Crown', giftIcon: '👑', totalCount: 2000, totalStars: 2000, estimatedUsd: 10.00),
        ],
        recentGifts: [
          StarGiftActivityModel(
            id: 'g1',
            senderName: 'Tanvir Ahmed',
            sourceType: 'Gift',
            starsCount: 0,
            giftName: 'Rocket',
            giftIcon: '🚀',
            giftCount: 3200,
            estimatedUsd: 16.00,
            createdAt: DateTime.now().subtract(const Duration(hours: 5)),
          ),
          StarGiftActivityModel(
            id: 'g2',
            senderName: 'Farhana Tech',
            sourceType: 'Gift',
            starsCount: 0,
            giftName: 'Diamond',
            giftIcon: '💎',
            giftCount: 3450,
            estimatedUsd: 17.25,
            createdAt: DateTime.now().subtract(const Duration(days: 2)),
          ),
        ],
      ),
      content: ContentPerformanceSummaryModel(
        totalViews: 148500,
        totalLikes: 38400,
        totalComments: 3200,
        totalShares: 1850,
        totalVideos: 68,
        totalShorts: 42,
        subscribers: 24500,
        followers: 14200,
        averageWatchDurationSeconds: 38.5,
        topContent: [
          CreatorTopContentItemModel(
            id: 'v1',
            title: 'Real-Time AI Voice Translation Demo',
            videoType: 'Full',
            thumbnailUrl: 'https://images.unsplash.com/photo-1516450360452-9312f5e86fc7?auto=format&fit=crop&w=400&q=80',
            viewsCount: 52400,
            likesCount: 3200,
            commentsCount: 1100,
            createdAt: DateTime.now().subtract(const Duration(days: 2)),
          ),
          CreatorTopContentItemModel(
            id: 'v2',
            title: 'SkayHigh Creator Tips & Growth',
            videoType: 'Quick',
            thumbnailUrl: 'https://images.unsplash.com/photo-1506744038136-46273834b3fb?auto=format&fit=crop&w=400&q=80',
            viewsCount: 38700,
            likesCount: 2800,
            commentsCount: 867,
            createdAt: DateTime.now().subtract(const Duration(days: 4)),
          ),
        ],
      ),
      monetization: MonetizationSummaryModel(
        totalEstimatedEarningsUsd: double.parse((starsUsd + 43.25 + 125.00).toStringAsFixed(2)),
        availableWalletUsd: 125.00,
        starsEarningsUsd: starsUsd,
        giftsEarningsUsd: 43.25,
      ),
    );
  }
}
