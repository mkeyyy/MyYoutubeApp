import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/youtube/v3.dart' as youtube;

import 'googleauthclient.dart';

void main() {
  runApp(const MyApp());
}

List<String> _scopes = <String>[
  youtube.YouTubeApi.youtubeReadonlyScope,
  "email"
];

final GoogleSignIn _googleSignIn = GoogleSignIn(
  scopes: _scopes,
  // You might need to specify the serverClientId if you created a Web Client ID
  serverClientId:
      "592534218426-umk50t4llo3v301fku02ti65ube5ku5c.apps.googleusercontent.com",
  // clientId:
  //     '592534218426-djt78ne5jq8ire7g0m02ho8ff7gkcesh.apps.googleusercontent.com',
);

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        // This is the theme of your application.
        //
        // TRY THIS: Try running your application with "flutter run". You'll see
        // the application has a purple toolbar. Then, without quitting the app,
        // try changing the seedColor in the colorScheme below to Colors.green
        // and then invoke "hot reload" (save your changes or press the "hot
        // reload" button in a Flutter-supported IDE, or press "r" if you used
        // the command line to start the app).
        //
        // Notice that the counter didn't reset back to zero; the application
        // state is not lost during the reload. To reset the state, use hot
        // restart instead.
        //
        // This works for code too, not just values: Most code changes can be
        // tested with just a hot reload.
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: LikedVideosScreen(),
    );
  }
}

class LikedVideosScreen extends StatefulWidget {
  @override
  _LikedVideosScreenState createState() => _LikedVideosScreenState();
}

Future<List<youtube.PlaylistItem>> fetchLikedVideos(
    GoogleSignInAccount account) async {
  // 1. Get the authentication headers (contains the Bearer token)
  final authHeaders = await account.authHeaders;

  // 2. Create the authenticated HTTP client
  final client = GoogleAuthClient(authHeaders);

  // 3. Create the YouTube API service instance
  final youtubeApi = youtube.YouTubeApi(client);

  try {
    // 4. Query the 'playlistItems' endpoint
    final response = await youtubeApi.playlistItems.list(
      // We need snippet (title, thumbnail) and contentDetails (video ID)
      ['snippet', 'contentDetails'],

      // 'LL' is the fixed ID for the currently logged-in user's "Liked videos" playlist
      playlistId: 'LL',

      maxResults: 50, // Fetch 25 videos at a time (max 50)
    );

    // 5. Extract and return the list of items

    printWrapped(response.items);
    print(response.items?.length);
    return response.items ?? [];
  } catch (e) {
    print("Error fetching liked videos: $e");
    return [];
  } finally {
    // Clean up the client
    client.close();
  }
}

void printWrapped(dynamic text) {
  const JsonEncoder encoder = JsonEncoder.withIndent('  ');

  // 2. Encode the Map into a formatted JSON string
  final String prettyJsonString = encoder.convert(text);
  // Set the chunk size for each log entry (e.g., 800 characters)
  final pattern = RegExp('.{1,800}');

  // Use the pattern to find chunks of the string and print them.
  pattern
      .allMatches(prettyJsonString)
      .forEach((match) => print('>>>>>>>>>>>>>PRINT==>${match.group(0)}'));
}

Future<GoogleSignInAccount?> signInUser() async {
  try {
    // Attempt to sign in silently first (if already authorized)
    GoogleSignInAccount? account = await _googleSignIn.signInSilently();

    // If silent sign-in fails, prompt the user
    if (account == null) {
      account = await _googleSignIn.signIn();
    }
    return account;
  } catch (error) {
    print("Error signing in: $error");
    return null;
  }
}

class _LikedVideosScreenState extends State<LikedVideosScreen> {
  bool _isLoading = false;
  List<youtube.PlaylistItem> _videos = [];
  String _statusMessage = 'Sign in to load liked videos.';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('My Liked Videos')),
      body: Center(
        child: _isLoading
            ? CircularProgressIndicator()
            : _videos.isEmpty
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(_statusMessage),
                      ElevatedButton(
                        onPressed: _loadVideos,
                        child: Text('Sign In with Google'),
                      ),
                    ],
                  )
                : ListView.separated(
                    itemCount: _videos.length,
                    itemBuilder: (context, index) {
                      final video = _videos[index];
                      return ListTile(
                        title: Text(video.snippet?.title ?? 'No Title'),
                        subtitle: Text(
                            video.snippet?.channelTitle ?? 'Unknown Channel'),
                        leading: Image.network(
                            video.snippet?.thumbnails?.default_?.url ?? ''),
                        // You can load thumbnails here using video.snippet?.thumbnails?.default_?.url
                      );
                    },
                    separatorBuilder: (BuildContext context, int index) {
                      return const Divider(
                        color: Colors.grey,
                        height: 1,
                        // The thickness of the Divider line itself
                        thickness: 1,
                        indent: 16,
                        // Optional: Indent from the left
                        endIndent: 16, // Optional: Indent from the right
                      );
                    },
                  ),
      ),
    );
  }

  void _loadVideos() async {
    setState(() {
      _isLoading = true;
      _statusMessage = 'Signing in...';
    });

    final account = await signInUser();

    if (account != null) {
      setState(() {
        _statusMessage = 'Fetching videos...';
      });
      _videos = await fetchLikedVideos(account);
      if (_videos.isEmpty) {
        _statusMessage = 'No liked videos found or API error.';
      }
    } else {
      _statusMessage = 'Authentication failed. Please try again.';
    }

    setState(() {
      _isLoading = false;
    });
  }
}
