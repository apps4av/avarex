import 'package:avaremp/ai/ai_usage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_ai/firebase_ai.dart' hide LatLng;
import 'package:firebase_auth/firebase_auth.dart';

/// Per-user monthly Flight Intelligence spend in Firestore.
///
/// Collection layout:
///   aiUsage/{uid}/months/{yyyy-MM}
class AiUsageLedger {
  AiUsageLedger._();
  static final AiUsageLedger instance = AiUsageLedger._();

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  String _requireUid() {
    final String? uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw StateError('Not signed in');
    }
    return uid;
  }

  DocumentReference<Map<String, dynamic>> _monthRef(String uid, String month) {
    return _db.collection('aiUsage').doc(uid).collection('months').doc(month);
  }

  Future<AiUsageSnapshot> readMonth({DateTime? now}) async {
    final String uid = _requireUid();
    final String month = AiUsage.monthId(now);
    final DocumentSnapshot<Map<String, dynamic>> snap =
        await _monthRef(uid, month).get(const GetOptions(source: Source.server));
    return _fromSnap(month, snap);
  }

  Future<AiUsageSnapshot> add(AiUsageDelta delta, {DateTime? now}) async {
    if (delta.costUsd <= 0 && delta.inputTokens <= 0 && delta.outputTokens <= 0 && delta.searchQueries <= 0) {
      return readMonth(now: now);
    }
    final String uid = _requireUid();
    final String month = AiUsage.monthId(now);
    final DocumentReference<Map<String, dynamic>> ref = _monthRef(uid, month);
    await _db.runTransaction((Transaction tx) async {
      final DocumentSnapshot<Map<String, dynamic>> snap = await tx.get(ref);
      final AiUsageSnapshot current = _fromSnap(month, snap);
      if (current.costUsd >= AiUsage.maxRecordedUsd) {
        return;
      }
      final double nextCost = current.costUsd + delta.costUsd;
      tx.set(ref, <String, Object?>{
        'month': month,
        'costUsd': nextCost > AiUsage.maxRecordedUsd ? AiUsage.maxRecordedUsd : nextCost,
        'inputTokens': current.inputTokens + delta.inputTokens,
        'outputTokens': current.outputTokens + delta.outputTokens,
        'searchQueries': current.searchQueries + delta.searchQueries,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
    return readMonth(now: now);
  }

  AiUsageSnapshot _fromSnap(String month, DocumentSnapshot<Map<String, dynamic>> snap) {
    final Map<String, dynamic>? data = snap.data();
    if (!snap.exists || data == null) {
      return AiUsageSnapshot(month: month, costUsd: 0);
    }
    return AiUsageSnapshot(
      month: month,
      costUsd: (data['costUsd'] as num?)?.toDouble() ?? 0,
      inputTokens: (data['inputTokens'] as num?)?.toInt() ?? 0,
      outputTokens: (data['outputTokens'] as num?)?.toInt() ?? 0,
      searchQueries: (data['searchQueries'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Collects token use for the question currently being answered.
class AiUsageMeter {
  static AiUsageDelta pending = const AiUsageDelta();

  static void reset() {
    pending = const AiUsageDelta();
  }

  static void add(AiUsageDelta delta) {
    pending = pending + delta;
  }

  static void addResponse(GenerateContentResponse? response, {int searchQueries = 0}) {
    add(AiUsage.fromResponse(response, searchQueries: searchQueries));
  }
}
