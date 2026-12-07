import 'package:cloud_functions/cloud_functions.dart';

class AccessGrantService {
  AccessGrantService({FirebaseFunctions? functions})
    : _functions =
          functions ?? FirebaseFunctions.instanceFor(region: 'us-central1');

  final FirebaseFunctions _functions;

  Future<Map<String, dynamic>> redeemShareToken(String token) async {
    final callable = _functions.httpsCallable('redeemShareToken');

    final result = await callable.call<Map<String, dynamic>>({
      'token': token.trim(),
    });

    return Map<String, dynamic>.from(result.data);
  }

  Future<Map<String, dynamic>> redeemEmergencyAccess(String code) async {
    final callable = _functions.httpsCallable('redeemEmergencyAccess');

    final result = await callable.call<Map<String, dynamic>>({
      'code': code.trim(),
    });

    return Map<String, dynamic>.from(result.data);
  }

  Future<void> revokeAccessGrant(String recipientUid) async {
    final callable = _functions.httpsCallable('revokeAccessGrant');

    await callable.call({'recipientUid': recipientUid.trim()});
  }
}
