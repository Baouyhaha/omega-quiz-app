import '../models/friend.dart';
import 'api_client.dart';
import 'app_sync.dart';

// FriendService — bạn bè (MH-15), gọi qua ApiClient dùng chung
// (token theo phiên đăng nhập, có timeout và tự làm mới token).
// Đã bỏ token truyền qua constructor tối 29/11/2026.
class FriendService {
  FriendService({ApiClient? api}) : _api = api ?? ApiClient();

  final ApiClient _api;

  Future<({List<Friend> friends, List<FriendRequest> pending})>
      getFriends() async {
    final data = await _api.get('friends');
    // Cập nhật chấm đỏ báo lời mời kết bạn mới (tab Hồ sơ +
    // mục Bạn bè ở MH-03 tự hiện theo số này).
    final pendingRaw = data['pendingRequests'] as List? ?? const [];
    AppSync.instance.friendRequestCount.value = pendingRaw.length;
    return (
      friends: (data['friends'] as List)
          .map((e) => Friend.fromJson(e as Map<String, dynamic>))
          .toList(),
      pending: (data['pendingRequests'] as List)
          .map((e) => FriendRequest.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<void> sendRequest(String email) async {
    await _api.post('friends/requests', {'email': email.trim()});
  }

  Future<void> acceptRequest(String requestId) async {
    await _api.post('friends/requests/$requestId/accept');
  }

  Future<void> rejectRequest(String requestId) async {
    await _api.delete('friends/requests/$requestId');
  }

  Future<void> cancelRequest(String requestId) async {
    await _api.delete('friends/requests/$requestId');
  }

  Future<void> unfriend(String userId) async {
    await _api.delete('friends/$userId');
  }
}
