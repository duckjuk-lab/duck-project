import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/env.dart';

/// 서버에 남은 키우는 펫 (`game_pets`)
class RemotePet {
  const RemotePet({
    required this.species,
    required this.totalFed,
    required this.adoptedAt,
    this.lastFedAt,
  });

  factory RemotePet.fromRow(Map<String, dynamic> row) => RemotePet(
    species: row['species'] as String,
    totalFed: (row['total_fed'] as num).toInt(),
    adoptedAt: DateTime.parse(row['adopted_at'] as String).toLocal(),
    lastFedAt: row['last_fed_at'] == null
        ? null
        : DateTime.parse(row['last_fed_at'] as String).toLocal(),
  );

  /// dog · cat · duck
  final String species;
  final int totalFed;
  final DateTime adoptedAt;
  final DateTime? lastFedAt;
}

/// 도감에 오른 펫 (`pet_dex`)
class RemoteDexEntry {
  const RemoteDexEntry({
    required this.species,
    required this.adoptedAt,
    required this.graduatedAt,
    required this.affectionTitle,
  });

  factory RemoteDexEntry.fromRow(Map<String, dynamic> row) => RemoteDexEntry(
    species: row['species'] as String,
    adoptedAt: DateTime.parse(row['adopted_at'] as String).toLocal(),
    graduatedAt: DateTime.parse(row['graduated_at'] as String).toLocal(),
    affectionTitle: row['affection_title'] as String? ?? '',
  );

  final String species;
  final DateTime adoptedAt;
  final DateTime graduatedAt;
  final String affectionTitle;
}

/// 키우는 펫·도감 서버 저장. 먹이로 자라는 것은 `feed_pet` 이 지갑과 함께 올린다.
class PetRepository {
  PetRepository(this._client);

  final SupabaseClient _client;

  /// 아직 없으면 null (첫 먹이·고르기 때 서버가 만든다)
  Future<RemotePet?> load() async {
    final row = await _client
        .from('game_pets')
        .select('species, total_fed, adopted_at, last_fed_at')
        .maybeSingle();
    return row == null ? null : RemotePet.fromRow(row);
  }

  Future<List<RemoteDexEntry>> dex() async {
    final rows = await _client
        .from('pet_dex')
        .select('species, adopted_at, graduated_at, affection_title')
        .order('graduated_at', ascending: false);
    return [for (final r in rows) RemoteDexEntry.fromRow(r)];
  }

  Future<void> choose(String species) =>
      _client.rpc<dynamic>('choose_pet', params: {'p_species': species});

  Future<void> welcomeFeed() => _client.rpc<dynamic>('welcome_feed');

  Future<void> startNext(String species, String affectionTitle) =>
      _client.rpc<dynamic>(
        'start_next_pet',
        params: {'p_species': species, 'p_affection_title': affectionTitle},
      );
}

/// 서버 없이 실행할 때(테스트, SUPABASE_URL 미설정)는 null
final petRepositoryProvider = Provider<PetRepository?>((ref) {
  if (!Env.hasSupabase) return null;
  return PetRepository(Supabase.instance.client);
});
