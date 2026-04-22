import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'config.dart';
import 'services/printer_service.dart';

String buildFormUrl(String satisfaction) {
  return '$kFormBaseUrl?$kFormEntryId=${Uri.encodeComponent(satisfaction)}';
}

Future<void> submitFormSilently(String satisfaction) async {
  if (kGasUrl.isEmpty || kGasUrl.contains('YOUR_')) return;
  try {
    final uri = Uri.parse(kGasUrl)
        .replace(queryParameters: {'satisfaction': satisfaction});
    final response = await http.get(uri);
    debugPrint('GAS status: ${response.statusCode}');
  } catch (e) {
    debugPrint('GAS error: $e');
  }
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  runApp(KioskApp());
}

class KioskApp extends StatelessWidget {
  const KioskApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'キオスクアプリ',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: TopScreen(),
    );
  }
}

class TopScreen extends StatefulWidget {
  const TopScreen({super.key});

  @override
  State<TopScreen> createState() => _TopScreenState();
}

class _TopScreenState extends State<TopScreen> {
  bool _navigating = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Column(
                children: [
                  Text(kWelcomeText, style: TextStyle(fontSize: 24)),
                  SizedBox(height: 8),
                  Text(
                    kQuestionText,
                    style: TextStyle(
                      fontSize: 32,
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: Column(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildCard(
                              context,
                              '😊',
                              '大変満足',
                              Colors.green,
                            ),
                          ),
                          SizedBox(width: 30),
                          Expanded(
                            child: _buildCard(context, '🙂', '満足', Colors.blue),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 30),
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildCard(
                              context,
                              '😐',
                              '普通',
                              Colors.orange,
                            ),
                          ),
                          SizedBox(width: 30),
                          Expanded(
                            child: _buildCard(context, '😠', '不満', Colors.red),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(
    BuildContext context,
    String emoji,
    String label,
    Color color,
  ) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: _navigating ? null : () {
          setState(() => _navigating = true);
          final formUrl = buildFormUrl(label);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  CommentConfirmScreen(satisfaction: label, formUrl: formUrl),
            ),
          ).whenComplete(() {
            if (mounted) setState(() => _navigating = false);
          });
        },
        borderRadius: BorderRadius.circular(16),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(emoji, style: TextStyle(fontSize: 80)),
              SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CommentConfirmScreen extends StatefulWidget {
  final String satisfaction;
  final String formUrl;

  const CommentConfirmScreen({
    super.key,
    required this.satisfaction,
    required this.formUrl,
  });

  @override
  State<CommentConfirmScreen> createState() => _CommentConfirmScreenState();
}

class _CommentConfirmScreenState extends State<CommentConfirmScreen> {
  bool _isPrinting = false;
  Timer? _inactivityTimer;

  @override
  void initState() {
    super.initState();
    _resetTimer();
  }

  void _resetTimer() {
    if (_isPrinting) return;
    _inactivityTimer?.cancel();
    _inactivityTimer = Timer(Duration(seconds: 5), () {
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    });
  }

  @override
  void dispose() {
    _inactivityTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _resetTimer,
      behavior: HitTestBehavior.translucent,
      child: Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Spacer(),
            Image.asset('assets/images/logo.png', width: 200, height: 200),
            SizedBox(height: 20),
            Text(
              kCommentQuestionText,
              style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold),
            ),
            Spacer(),
            Padding(
              padding: EdgeInsets.all(60),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isPrinting ? null : () async {
                        setState(() => _isPrinting = true);
                        _inactivityTimer?.cancel();
                        final navigator = Navigator.of(context);
                        await PrinterService.printQrReceipt(
                          widget.satisfaction,
                          widget.formUrl,
                        );
                        navigator.pushReplacement(
                          MaterialPageRoute(
                            builder: (context) => CompletionScreen(
                              message: kReceiptText,
                              subMessage: kQrCommentText,
                              showDate: true,
                            ),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        padding: EdgeInsets.symmetric(vertical: 40),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        'はい',
                        style: TextStyle(fontSize: 32, color: Colors.white),
                      ),
                    ),
                  ),
                  SizedBox(width: 40),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        _inactivityTimer?.cancel();
                        final navigator = Navigator.of(context);
                        submitFormSilently(widget.satisfaction);
                        navigator.pushReplacement(
                          MaterialPageRoute(
                            builder: (context) => CompletionScreen(
                              message: kThankYouText,
                              showLogo: true,
                            ),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey[300],
                        padding: EdgeInsets.symmetric(vertical: 40),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        'いいえ',
                        style: TextStyle(fontSize: 32, color: Colors.black87),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }
}

class CompletionScreen extends StatefulWidget {
  final String message;
  final String? subMessage;
  final bool showDate;
  final bool showLogo;

  const CompletionScreen({
    super.key,
    required this.message,
    this.subMessage,
    this.showDate = false,
    this.showLogo = false,
  });

  @override
  State<CompletionScreen> createState() => _CompletionScreenState();
}

class _CompletionScreenState extends State<CompletionScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(seconds: 5), () {
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dateText = '${now.year}年${now.month}月${now.day}日';

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 60),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.showLogo) ...[
                  Image.asset(
                    'assets/images/logo.png',
                    width: 200,
                    height: 200,
                  ),
                  SizedBox(height: 30),
                ],
                Text(
                  widget.message,
                  style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                if (widget.subMessage != null) ...[
                  SizedBox(height: 20),
                  Text(
                    widget.subMessage!,
                    style: TextStyle(fontSize: 24, color: Colors.grey[600]),
                    textAlign: TextAlign.center,
                  ),
                ],
                if (widget.showDate) ...[
                  SizedBox(height: 30),
                  Text(
                    '※QRは当日のみ有効です。',
                    style: TextStyle(fontSize: 20, color: Colors.grey[700]),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 10),
                  Text(
                    dateText,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
