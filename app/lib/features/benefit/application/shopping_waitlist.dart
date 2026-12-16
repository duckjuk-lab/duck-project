import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/waitlist_repository.dart';

/// 쇼핑 적립 "되면 알려주세요"를 눌렀는지.
/// 서버가 있으면 서버 기록을 읽고, 누르면 서버에 남긴다 (실패해도 화면은 신청한 것으로 둔다).
class ShoppingWaitlistController extends Notifier<bool> {
  @override
  bool build() {
    final repo = ref.watch(waitlistRepositoryProvider);
    if (repo != null) unawaited(_load(repo));
    return false;
  }

  Future<void> _load(WaitlistRepository repo) async {
    try {
      if (await repo.joined(shoppingCashbackFeature)) state = true;
    } on Object {
      // 읽지 못하면 안 누른 것으로 둔다 (다시 누르면 서버가 한 번으로 센다)
    }
  }

  /// 신청. 처음이면 true.
  Future<bool> join() async {
    if (state) return false;
    state = true;
    final repo = ref.read(waitlistRepositoryProvider);
    try {
      await repo?.join(shoppingCashbackFeature);
    } on Object {
      // 수요 집계용이라 실패해도 사용자를 막지 않는다
    }
    return true;
  }
}

final shoppingWaitlistProvider =
    NotifierProvider<ShoppingWaitlistController, bool>(
      ShoppingWaitlistController.new,
    );
