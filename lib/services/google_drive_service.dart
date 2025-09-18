import 'dart:async';
// import 'package:course_app/constants/logger.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;

final googleSignIn = GoogleSignIn(
  clientId:
      '432468008264-s9jkau966k0r4v0epgocalejt5ch0j4r.apps.googleusercontent.com',
  scopes: [
    drive.DriveApi.driveFileScope, // Upload and manage Drive files
  ],
);

Future<http.Client?> getAuthenticatedClient() async {
  final account = await googleSignIn.signIn();
  // logger.d("Is login successfully?:${account == null}");
  if (account == null) return null;
  // logger.i("✅ Google Sign-In success: ${account.email}");
  final headers = await account.authHeaders;
  return GoogleHttpClient(headers);
}

class GoogleHttpClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _client = http.Client();

  GoogleHttpClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.addAll(_headers);
    return _client.send(request);
  }

  @override
  void close() {
    _client.close();
  }
}
