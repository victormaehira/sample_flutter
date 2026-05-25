import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'native_bridge.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'sample_flutter',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const MyHomePage(title: 'generateBearerKey'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  String _status = 'Pressione "Gerar chaves" para chamar o Swift nativo.';
  bool _loading = false;

  Future<void> _generateKeys() async {
    setState(() {
      _loading = true;
      _status = 'Gerando par RSA no keychain...';
    });

    try {
      final pem = await NativeBridge.generateBearerKey();
      setState(() => _status = pem);
    } on PlatformException catch (e) {
      setState(() => _status = 'Erro: ${e.message ?? e.code}');
    } on MissingPluginException catch (e) {
      setState(() => _status = 'Plugin ausente: ${e.message}');
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ElevatedButton(
              onPressed: _loading ? null : _generateKeys,
              child: Text(_loading ? 'Gerando...' : 'Gerar chaves'),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: SingleChildScrollView(
                child: SelectableText(
                  _status,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontFamily: 'monospace',
                      ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
