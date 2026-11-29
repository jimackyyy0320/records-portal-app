import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import '../models/portal_models.dart';
import 'local_database.dart';
import 'session_service.dart';

class ApiException implements Exception {
  final String message;

  /// `true` when the backend actively responded with a structured rejection
  /// (`{"success": false}` or `{"status": "ERROR"}`), as opposed to a network
  /// timeout or offline transport failure. Server rejections must NEVER be
  /// silently masked by stale offline `kv_cache` data.
  final bool isServerRejection;

  const ApiException(
    this.message, {
    this.isServerRejection = false,
  });

  @override
  String toString() => message;
}

class ApiService {
  ApiService._();

  static final ApiService instance = ApiService._();
  final http.Client _client = http.Client();

  /// Validates a decoded server response map and throws an [ApiException]
  /// with `isServerRejection: true` when the server actively rejected the call.
  static void assertServerSuccess(
    Map<String, dynamic> res, {
    String fallbackMessage = 'Request failed.',
    bool checkStatusErrorOnly = false,
  }) {
    if (checkStatusErrorOnly) {
      if (res['status'] == 'ERROR') {
        throw ApiException(
          res['message']?.toString() ?? fallbackMessage,
          isServerRejection: true,
        );
      }
      return;
    }
    if (res['success'] != true) {
      throw ApiException(
        res['message']?.toString() ?? fallbackMessage,
        isServerRejection: true,
      );
    }
  }

  /// Sends a JSON RPC action to Google Apps Script (`doPost`) and transparently
  /// follows Google's 302 redirect (`script.googleusercontent.com/macros/echo`).
  Future<Map<String, dynamic>> postAction(
    String action, [
    Map<String, dynamic>? payload,
    Duration timeout = const Duration(seconds: 28),
  ]) async {
    final scriptUrl = await AppConfig.getScriptUrl();
    if (!AppConfig.isConfiguredUrl(scriptUrl)) {
      throw const ApiException(
        'Portal backend endpoint is unavailable. Please contact your instructor.',
      );
    }

    final body = <String, dynamic>{
      'action': action,
      if (payload != null) ...payload,
    };

    http.Response response;
    try {
      final request = http.Request('POST', Uri.parse(scriptUrl))
        ..followRedirects = false
        ..headers['Content-Type'] = 'text/plain;charset=utf-8'
        ..headers['Accept'] = 'application/json'
        ..body = jsonEncode(body);

      final streamed = await _client.send(request).timeout(timeout);
      response = await http.Response.fromStream(streamed);

      // Google Apps Script returns 302 Moved Temporarily on POST with Location
      // pointing to script.googleusercontent.com/macros/echo?... (which accepts GET)
      int redirects = 0;
      while ((response.statusCode == 301 ||
              response.statusCode == 302 ||
              response.statusCode == 303 ||
              response.statusCode == 307 ||
              response.statusCode == 308) &&
          redirects < 5) {
        final location = response.headers['location'];
        if (location == null || location.isEmpty) break;
        response = await _client
            .get(Uri.parse(location), headers: {'Accept': 'application/json'})
            .timeout(timeout);
        redirects++;
      }
    } on TimeoutException {
      throw const ApiException('Connection timed out. Check your internet.');
    } catch (e) {
      throw ApiException('Network error: $e');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException('Server returned HTTP ${response.statusCode}.');
    }

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
      throw const ApiException('Unexpected response format from server.');
    } catch (_) {
      throw const ApiException(
        'Invalid JSON from Apps Script. Ensure your Web App is deployed with "Who has access: Anyone".',
      );
    }
  }

  // ─────────────────────────────────────────────────────────────
  //  SYSTEM & AUTHENTICATION ENDPOINTS
  // ─────────────────────────────────────────────────────────────

  Future<SystemStatus> getSystemStatus() async {
    try {
      final res = await postAction('getSystemStatus');
      assertServerSuccess(
        res,
        fallbackMessage: 'System status error',
        checkStatusErrorOnly: true,
      );
      final status = SystemStatus.fromJson(res);
      await LocalDatabase.instance.putCache('system_status', status.toJson());
      return status;
    } on ApiException catch (e) {
      if (e.isServerRejection) rethrow;
      final cached = await LocalDatabase.instance.getCache('system_status');
      if (cached != null) {
        return SystemStatus.fromJson(cached);
      }
      rethrow;
    } catch (e) {
      final cached = await LocalDatabase.instance.getCache('system_status');
      if (cached != null) {
        return SystemStatus.fromJson(cached);
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> registerStudent({
    required String id,
    required String bdate,
    required String password,
  }) {
    return postAction('registerStudent', {
      'id': id,
      'bdate': bdate,
      'password': password,
    });
  }

  Future<Map<String, dynamic>> loginStudent({
    required String id,
    required String password,
  }) {
    return postAction('loginStudent', {'id': id, 'password': password});
  }

  Future<Map<String, dynamic>> loginFaculty({
    required String id,
    required String password,
  }) {
    return postAction('loginFaculty', {'id': id, 'password': password});
  }

  Future<Map<String, dynamic>> saveStudentProfile({
    required String id,
    required StudentProfile profile,
  }) {
    return postAction('saveStudentProfile', {
      'id': id,
      'profileData': profile.toJson(),
    });
  }

  Future<Map<String, dynamic>> generateAndSendOTP(String id) {
    return postAction('generateAndSendOTP', {'id': id});
  }

  Future<Map<String, dynamic>> verifyOTPAndResetPassword({
    required String id,
    required String otp,
    required String newPassword,
  }) {
    return postAction('verifyOTPAndResetPassword', {
      'id': id,
      'otp': otp,
      'newPassword': newPassword,
    });
  }

  // ─────────────────────────────────────────────────────────────
  //  STUDENT & FACULTY PORTAL DATA ENDPOINTS (WITH OFFLINE CACHE)
  // ─────────────────────────────────────────────────────────────

  Future<SubjectDashboardData> fetchSubjectData({
    required String id,
    required String subjectCode,
    required bool isFaculty,
  }) async {
    final cacheKey = 'subj_data_${id}_${subjectCode}_$isFaculty';
    try {
      final res = await postAction('fetchSubjectData', {
        'id': id,
        'subjectCode': subjectCode,
        'isFaculty': isFaculty,
      });
      assertServerSuccess(res, fallbackMessage: 'Failed to load data');
      await LocalDatabase.instance.putCache(cacheKey, res);
      return SubjectDashboardData.fromJson(res);
    } on ApiException catch (e) {
      if (e.isServerRejection) rethrow;
      final cached = await LocalDatabase.instance.getCache(cacheKey);
      if (cached != null) {
        return SubjectDashboardData.fromJson(cached);
      }
      rethrow;
    } catch (e) {
      final cached = await LocalDatabase.instance.getCache(cacheKey);
      if (cached != null) {
        return SubjectDashboardData.fromJson(cached);
      }
      rethrow;
    }
  }

  Future<List<List<dynamic>>> fetchSubjectRoster(String subjectCode) async {
    final cacheKey = 'roster_$subjectCode';
    try {
      final res = await postAction('fetchSubjectRoster', {
        'subjectCode': subjectCode,
      });
      assertServerSuccess(
        res,
        fallbackMessage: 'Failed to load subject roster',
      );
      await LocalDatabase.instance.putCache(cacheKey, res);
      return _parseSheetMatrix(res['sheetData']);
    } on ApiException catch (e) {
      if (e.isServerRejection) rethrow;
      final cached = await LocalDatabase.instance.getCache(cacheKey);
      if (cached != null) {
        return _parseSheetMatrix(cached['sheetData']);
      }
      rethrow;
    } catch (e) {
      final cached = await LocalDatabase.instance.getCache(cacheKey);
      if (cached != null) {
        return _parseSheetMatrix(cached['sheetData']);
      }
      rethrow;
    }
  }

  List<List<dynamic>> _parseSheetMatrix(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<List>()
        .map((row) => List<dynamic>.from(row))
        .toList();
  }

  Future<Map<String, dynamic>> updateCellData({
    required String subjectCode,
    required int rowIndex,
    required int colIndex,
    required String newValue,
    required String studentId,
  }) {
    return postAction('updateCellData', {
      'subjectCode': subjectCode,
      'rowIndex': rowIndex,
      'colIndex': colIndex,
      'newValue': newValue,
      'studentId': studentId,
    });
  }

  Future<List<ReviewerFile>> fetchReviewerFiles(String subjectCode) async {
    final cacheKey = 'reviewers_$subjectCode';
    try {
      final res = await postAction('fetchReviewerFiles', {
        'subjectCode': subjectCode,
      });
      if (res['success'] != true) {
        return const [];
      }
      await LocalDatabase.instance.putCache(cacheKey, res);
      return _parseReviewerList(res['files']);
    } catch (_) {
      final cached = await LocalDatabase.instance.getCache(cacheKey);
      if (cached != null) {
        return _parseReviewerList(cached['files']);
      }
      return const [];
    }
  }

  List<ReviewerFile> _parseReviewerList(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((f) => ReviewerFile.fromJson(Map<String, dynamic>.from(f)))
        .toList();
  }

  Future<String> fetchRawHtmlContent(String fileId) async {
    final res = await postAction('fetchRawHtmlContent', {'fileId': fileId});
    if (res['success'] != true) {
      throw ApiException(
        res['message']?.toString() ?? 'Failed to load HTML presentation.',
      );
    }
    return res['content']?.toString() ?? '';
  }

  Future<String?> getStudentAvatar(String id) async {
    try {
      final res = await postAction('getStudentAvatar', {'id': id});
      return res['avatar']?.toString();
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, String>> getMultipleAvatars(List<String> ids) async {
    try {
      final res = await postAction('getMultipleAvatars', {'ids': ids});
      final map = <String, String>{};
      if (res['avatars'] is Map) {
        (res['avatars'] as Map).forEach((k, v) {
          if (k != null && v != null && v.toString().isNotEmpty) {
            map[k.toString()] = v.toString();
          }
        });
      }
      return map;
    } catch (_) {
      return const {};
    }
  }

  Future<Map<String, dynamic>> uploadStudentAvatar({
    required String id,
    required String dataUrl,
  }) {
    return postAction('uploadStudentAvatar', {'id': id, 'dataUrl': dataUrl});
  }

  Future<Map<String, dynamic>> removeStudentAvatar(String id) {
    return postAction('removeStudentAvatar', {'id': id});
  }

  /// Dedicated JSON cloud storage for Virtual School manifests, RPG progress,
  /// and Chronicles of the Sovereign saves, completely isolated from student
  /// profile avatar images. Falls back transparently to legacy avatar JSON
  /// slots if an older Apps Script deployment has not been updated yet.
  Future<Map<String, dynamic>> saveLobbyCloudData({
    required String slotKey,
    required String dataJson,
  }) async {
    final res = await postAction('saveLobbyCloudData', {
      'slotKey': slotKey,
      'dataJson': dataJson,
    });
    if (res['success'] == true) return res;
    final msg = (res['message']?.toString() ?? '').toLowerCase();
    if (msg.contains('unknown action')) {
      final encoded = base64Encode(utf8.encode(dataJson));
      return uploadStudentAvatar(
        id: slotKey,
        dataUrl: 'data:application/json;base64,$encoded',
      );
    }
    return res;
  }

  /// Fetches dedicated JSON cloud storage for [slotKey], with automatic
  /// backward-compatible fallback to legacy JSON avatar slots.
  Future<String?> getLobbyCloudData(String slotKey) async {
    try {
      final res = await postAction('getLobbyCloudData', {'slotKey': slotKey});
      if (res['success'] == true) {
        final raw = res['dataJson']?.toString();
        if (raw != null && raw.trim().isNotEmpty) {
          return raw;
        }
      }
    } catch (_) {}

    // Backward-compatible fallback for older deployments or pre-migration saves
    try {
      final rawDataUrl = await getStudentAvatar(slotKey);
      if (rawDataUrl == null || !rawDataUrl.contains(',')) return null;
      final b64 = rawDataUrl.split(',').last.trim();
      if (b64.isEmpty) return null;
      return utf8.decode(base64Decode(b64));
    } catch (_) {
      return null;
    }
  }

  /// Loads the student's permanent Google Sheets `Account Progress` row,
  /// detecting immediately if the student's account was deleted from Google Sheets.
  Future<({bool accountDeleted, int revision, String? dataJson, bool reachable})>
      loadAccountProgress({
    required String userId,
    required bool isFaculty,
  }) async {
    final cleanId = userId.trim();
    if (cleanId.isEmpty || cleanId == 'guest') {
      return (accountDeleted: false, revision: 0, dataJson: null, reachable: false);
    }

    try {
      final res = await postAction('loadAccountProgress', {
        'userId': cleanId,
        'isFaculty': isFaculty,
      });
      if (res['accountDeleted'] == true || res['code'] == 'ACCOUNT_DELETED') {
        return (accountDeleted: true, revision: 0, dataJson: null, reachable: true);
      }
      if (res['success'] == true) {
        final raw = res['dataJson']?.toString();
        final rev = (res['revision'] as num?)?.toInt() ?? 0;
        return (
          accountDeleted: false,
          revision: rev,
          dataJson: (raw != null && raw.trim().isNotEmpty) ? raw : null,
          reachable: true,
        );
      }

      // Backward-compatible fallback if the Apps Script Web App hasn't been redeployed yet
      final msg = (res['message']?.toString() ?? '').toLowerCase();
      if (msg.contains('unknown action')) {
        final legacyJson = await getLobbyCloudData('999999003_$cleanId');
        return (
          accountDeleted: false,
          revision: legacyJson != null ? 1 : 0,
          dataJson: legacyJson,
          reachable: true,
        );
      }
    } catch (_) {
      return (accountDeleted: false, revision: 0, dataJson: null, reachable: false);
    }

    return (accountDeleted: false, revision: 0, dataJson: null, reachable: false);
  }

  /// Writes the unified account-bound save directly into the Master Google Sheet's
  /// `Account Progress` tab (with transparent fallback to `saveLobbyCloudData` prior to script update).
  Future<({bool success, bool accountDeleted, int revision})> saveAccountProgress({
    required String userId,
    required String userName,
    required bool isFaculty,
    required int level,
    required int xp,
    required int sealsCount,
    required int revision,
    required String dataJson,
  }) async {
    final cleanId = userId.trim();
    if (cleanId.isEmpty || cleanId == 'guest') {
      return (success: false, accountDeleted: false, revision: revision);
    }

    try {
      final res = await postAction('saveAccountProgress', {
        'userId': cleanId,
        'userName': userName,
        'isFaculty': isFaculty,
        'level': level,
        'xp': xp,
        'sealsCount': sealsCount,
        'revision': revision,
        'dataJson': dataJson,
      });
      if (res['accountDeleted'] == true || res['code'] == 'ACCOUNT_DELETED') {
        return (success: false, accountDeleted: true, revision: 0);
      }
      if (res['success'] == true) {
        final nextRev = (res['revision'] as num?)?.toInt() ?? revision;
        return (success: true, accountDeleted: false, revision: nextRev);
      }

      final msg = (res['message']?.toString() ?? '').toLowerCase();
      if (msg.contains('unknown action')) {
        final fallbackRes = await saveLobbyCloudData(
          slotKey: '999999003_$cleanId',
          dataJson: dataJson,
        );
        return (
          success: fallbackRes['success'] == true,
          accountDeleted: false,
          revision: revision,
        );
      }
    } catch (_) {}

    return (success: false, accountDeleted: false, revision: revision);
  }

  /// Fetches all claimed Grade 11 & Grade 12 classroom desks and custom SpriteCast
  /// table designs so every student sees classmates' desk designs even when offline.
  Future<List<Map<String, dynamic>>> getClassroomDesks() async {
    try {
      final res = await postAction('getClassroomDesks', const {});
      if (res['success'] == true && res['desks'] is List) {
        return (res['desks'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      final msg = (res['message']?.toString() ?? '').toLowerCase();
      if (msg.contains('unknown action')) {
        final fallbackRaw =
            await getLobbyCloudData('999999004_classroom_desks');
        if (fallbackRaw != null && fallbackRaw.trim().isNotEmpty) {
          final decoded = jsonDecode(fallbackRaw);
          if (decoded is Map && decoded['desks'] is List) {
            return (decoded['desks'] as List)
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          }
        }
      }
    } catch (_) {}
    return const <Map<String, dynamic>>[];
  }

  /// Atomically claims (or updates table decor on) a Grade 11 / Grade 12 classroom desk
  /// in the Master Google Sheet's `Classroom Desks` tab (with transparent fallback slot).
  Future<({bool success, bool conflict, String? ownerNickname})>
      claimClassroomDesk({
    required String deskSpotId,
    required String classroomId,
    required String userId,
    required String nickname,
    required String decorCompact,
    int revision = 1,
  }) async {
    final cleanUser = userId.trim();
    final cleanDesk = deskSpotId.trim();
    if (cleanUser.isEmpty || cleanUser == 'guest' || cleanDesk.isEmpty) {
      return (success: false, conflict: false, ownerNickname: null);
    }
    try {
      final res = await postAction('claimClassroomDesk', {
        'deskSpotId': cleanDesk,
        'classroomId': classroomId,
        'userId': cleanUser,
        'nickname': nickname.trim(),
        'decorCompact': decorCompact,
        'revision': revision,
      });
      if (res['conflict'] == true) {
        return (
          success: false,
          conflict: true,
          ownerNickname: res['ownerNickname']?.toString(),
        );
      }
      if (res['success'] == true) {
        return (success: true, conflict: false, ownerNickname: null);
      }
      final msg = (res['message']?.toString() ?? '').toLowerCase();
      if (msg.contains('unknown action')) {
        final existing = await getClassroomDesks();
        for (final row in existing) {
          if (row['deskSpotId']?.toString() == cleanDesk &&
              row['userId']?.toString() != cleanUser) {
            return (
              success: false,
              conflict: true,
              ownerNickname: row['nickname']?.toString(),
            );
          }
        }
        final updated = existing
            .where((r) =>
                r['userId']?.toString() != cleanUser &&
                r['deskSpotId']?.toString() != cleanDesk)
            .toList()
          ..add(<String, dynamic>{
            'deskSpotId': cleanDesk,
            'classroomId': classroomId,
            'userId': cleanUser,
            'nickname': nickname.trim(),
            'decorCompact': decorCompact,
            'updatedAtMs': DateTime.now().millisecondsSinceEpoch,
            'revision': revision,
          });
        final saved = await saveLobbyCloudData(
          slotKey: '999999004_classroom_desks',
          dataJson: jsonEncode(<String, dynamic>{'desks': updated}),
        );
        return (
          success: saved['success'] == true,
          conflict: false,
          ownerNickname: null,
        );
      }
    } catch (_) {}
    return (success: false, conflict: false, ownerNickname: null);
  }

  // ─────────────────────────────────────────────────────────────
  //  SCANNER BOOTSTRAP ("Reference" Col C) & BATCH SYNC (FACULTY ONLY)
  // ─────────────────────────────────────────────────────────────

  Future<({List<String> subjects, Map<String, String> students})>
      fetchScannerBootstrap({UserSession? sessionOverride}) async {
    if (sessionOverride != null && sessionOverride.isFaculty) {
      await SessionService.instance
          .persistScannerSyncCredentials(sessionOverride);
    }
    final creds = sessionOverride != null && sessionOverride.isFaculty
        ? (
            facultyId: sessionOverride.id.trim(),
            scannerAuthToken: (sessionOverride.scannerAuthToken ?? '').trim(),
          )
        : await SessionService.instance.getScannerSyncCredentials();
    if (creds == null || creds.facultyId.isEmpty) {
      return (subjects: <String>[], students: <String, String>{});
    }
    try {
      final res = await postAction('getScannerBootstrap', {
        'facultyId': creds.facultyId,
        'scannerAuthToken': creds.scannerAuthToken,
      });
      if (res['success'] == true) {
        final subjects = (res['subjects'] as List?)
                ?.map((e) => e.toString().trim())
                .where((e) => e.isNotEmpty)
                .toList() ??
            <String>[];
        final students = <String, String>{};
        if (res['students'] is Map) {
          (res['students'] as Map).forEach((k, v) {
            if (k != null && v != null) {
              students[k.toString().trim()] = v.toString().trim();
            }
          });
        }
        await LocalDatabase.instance.saveReferenceBootstrap(
          subjects: subjects,
          students: students,
        );
        return (subjects: subjects, students: students);
      }
    } catch (_) {}
    return LocalDatabase.instance.getCachedReferenceBootstrap();
  }

  Future<Map<String, dynamic>> syncScanBatch(
    List<ScanLogEntry> logs, {
    String? facultyId,
    String? scannerAuthToken,
  }) async {
    String? resolvedFacultyId = facultyId?.trim();
    String? resolvedToken = scannerAuthToken?.trim();
    if (resolvedFacultyId == null ||
        resolvedFacultyId.isEmpty ||
        resolvedToken == null ||
        resolvedToken.isEmpty) {
      final creds = await SessionService.instance.getScannerSyncCredentials();
      if (creds == null) {
        return {
          'success': false,
          'message': 'Unauthorized: Faculty access is required to sync scans.',
        };
      }
      resolvedFacultyId = creds.facultyId;
      resolvedToken = creds.scannerAuthToken;
    }
    return postAction(
      'syncScanBatch',
      {
        'facultyId': resolvedFacultyId,
        'scannerAuthToken': resolvedToken,
        'logs': logs.map((e) => e.toSyncJson()).toList(),
      },
      const Duration(seconds: 40),
    );
  }
}
