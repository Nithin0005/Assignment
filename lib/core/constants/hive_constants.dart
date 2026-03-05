class HiveConstants {
  static const String actionQueueBox = 'action_queue';
  static const String notesCacheBox = 'notes_cache';
  static const String cacheMetaBox = 'cache_meta';
  static const String ttlKey = 'notes_cache_ttl';
  // Bonus: Simple TTL for cached reads — 60 seconds
  static const int cacheTtlSeconds = 60;
}
