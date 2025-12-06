import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; 
import 'package:flutter_secure_storage/flutter_secure_storage.dart'; // ✅ ΝΕΑ ΒΙΒΛΙΟΘΗΚΗ ΑΣΦΑΛΕΙΑΣ
import 'crypto_service.dart'; 

void main() {
  try {
    final _ = CryptoService();
    runApp(const CryptoApp());
  } catch (e) {
    runApp(ErrorApp(errorMessage: e.toString()));
  }
}

// ------------------------------------------------------------------
// Error App
// ------------------------------------------------------------------
class ErrorApp extends StatelessWidget {
  final String errorMessage;
  const ErrorApp({super.key, required this.errorMessage});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: Text('Σφάλμα: $errorMessage', style: const TextStyle(color: Colors.red)),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------
// Main App
// ------------------------------------------------------------------
class CryptoApp extends StatelessWidget {
  const CryptoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Crypto Tool',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color.fromARGB(255, 66, 187, 70),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: const Color.fromARGB(255, 66, 187, 70),
        useMaterial3: true,
        brightness: Brightness.dark,
      ),
      themeMode: ThemeMode.system, 
      home: const CryptoToolScreen(),
    );
  }
}

// ------------------------------------------------------------------
// Screen
// ------------------------------------------------------------------
class CryptoToolScreen extends StatefulWidget {
  const CryptoToolScreen({super.key});

  @override
  State<CryptoToolScreen> createState() => _CryptoToolScreenState();
}

class _CryptoToolScreenState extends State<CryptoToolScreen> {
  final CryptoService _cryptoService = CryptoService();
  final TextEditingController _inputController = TextEditingController();
  final TextEditingController _outputController = TextEditingController();

  // ✅ ΔΗΜΙΟΥΡΓΙΑ ΤΟΥ ΑΣΦΑΛΟΥΣ ΧΩΡΟΥ ΑΠΟΘΗΚΕΥΣΗΣ
  final _storage = const FlutterSecureStorage();

  // --- STATE ---
  String _currentOperation = 'Κρυπτογράφηση';
  
  // Launcher Settings
  String _launcherAppName = 'Crypto Tool';
  String _currentSelectedIconKey = 'default';
  
  // Security (ΔΥΟ ΔΙΑΦΟΡΕΤΙΚΟΙ ΚΩΔΙΚΟΙ)
  String? _encryptPassword; // Κωδικός για Κρυπτογράφηση
  String? _decryptPassword; // Κωδικός για Αποκρυπτογράφηση

  final Map<String, IconData> availableLauncherIcons = {
    'default': Icons.lock,
    'alt_key': Icons.vpn_key,
    'alt_finger': Icons.fingerprint,
  };

  @override
  void initState() {
    super.initState();
    _loadAllPreferences();
  }

  @override
  void dispose() {
    _inputController.dispose();
    _outputController.dispose();
    super.dispose();
  }

  // --- LOADING PREFERENCES (SECURELY) ---
  Future<void> _loadAllPreferences() async {
    // Διαβάζουμε από το Secure Storage (όχι απλό αρχείο)
    final appName = await _storage.read(key: 'launcherAppName');
    final iconKey = await _storage.read(key: 'launcherIconKey');
    final passEnc = await _storage.read(key: 'passEncrypt');
    final passDec = await _storage.read(key: 'passDecrypt');

    setState(() {
      _launcherAppName = appName ?? 'Crypto Tool';
      _currentSelectedIconKey = iconKey ?? 'default';
      _encryptPassword = passEnc;
      _decryptPassword = passDec;
    });

    // Αν λείπει κάποιος από τους δύο, ζητάμε Setup (Πρώτη φορά)
    if (_encryptPassword == null || _decryptPassword == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showFirstTimeSetupDialog());
    }
  }

  Future<void> _savePreferences(String name, String iconKey) async {
    // Αποθήκευση στο Secure Storage
    await _storage.write(key: 'launcherAppName', value: name);
    await _storage.write(key: 'launcherIconKey', value: iconKey);
    
    setState(() {
      _launcherAppName = name;
      _currentSelectedIconKey = iconKey;
    });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Οι ρυθμίσεις αποθηκεύτηκαν ασφαλώς!')));
  }

  // --- SECURITY LOGIC ---
  
  // 1. Διάλογος ΠΡΩΤΗΣ ΕΓΚΑΤΑΣΤΑΣΗΣ (Ορισμός 2 Κωδικών)
  void _showFirstTimeSetupDialog() {
    final encryptPassCtrl = TextEditingController();
    final decryptPassCtrl = TextEditingController();
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return WillPopScope(
          onWillPop: () async => false,
          child: AlertDialog(
            title: const Text('Ορισμός Κωδικών Ασφαλείας'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Οι κωδικοί θα αποθηκευτούν κρυπτογραφημένοι στο Secure Storage της συσκευής.', style: TextStyle(fontSize: 12, color: Colors.grey)),
                  const SizedBox(height: 20),
                  
                  // Πεδίο 1: Κωδικός Κρυπτογράφησης
                  TextField(
                    controller: encryptPassCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Κωδικός για ΚΡΥΠΤΟΓΡΑΦΗΣΗ',
                      prefixIcon: Icon(Icons.lock_outline),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 15),
                  
                  // Πεδίο 2: Κωδικός Αποκρυπτογράφησης
                  TextField(
                    controller: decryptPassCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Κωδικός για ΑΠΟΚΡΥΠΤΟΓΡΑΦΗΣΗ',
                      prefixIcon: Icon(Icons.lock_open),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              ElevatedButton(
                onPressed: () async {
                  final p1 = encryptPassCtrl.text;
                  final p2 = decryptPassCtrl.text;

                  if (p1.isEmpty || p2.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Συμπληρώστε και τους δύο κωδικούς!')));
                    return;
                  }

                  if (p1 == p2) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Οι κωδικοί πρέπει να είναι ΔΙΑΦΟΡΕΤΙΚΟΙ!'), backgroundColor: Colors.orange));
                    return;
                  }

                  // ✅ ΑΠΟΘΗΚΕΥΣΗ ΜΕ ΚΡΥΠΤΟΓΡΑΦΗΣΗ
                  await _storage.write(key: 'passEncrypt', value: p1);
                  await _storage.write(key: 'passDecrypt', value: p2);
                  
                  setState(() {
                    _encryptPassword = p1;
                    _decryptPassword = p2;
                  });
                  
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Οι κωδικοί ασφαλίστηκαν!')));
                },
                child: const Text('Αποθήκευση & Έναρξη'),
              ),
            ],
          ),
        );
      },
    );
  }

  // 2. Γενικός Έλεγχος Κωδικού πριν την ενέργεια
  void _verifyPasswordAndExecute({required bool isEncrypting, required VoidCallback onSuccess}) {
    final passCheckController = TextEditingController();
    final requiredPass = isEncrypting ? _encryptPassword : _decryptPassword;
    final title = isEncrypting ? 'Κωδικός Κρυπτογράφησης' : 'Κωδικός Αποκρυπτογράφησης';

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(title),
          content: TextField(
            controller: passCheckController,
            obscureText: true,
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'Εισάγετε τον κωδικό',
              border: const OutlineInputBorder(),
              prefixIcon: Icon(isEncrypting ? Icons.lock_outline : Icons.lock_open),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Ακύρωση')),
            ElevatedButton(
              onPressed: () {
                if (passCheckController.text == requiredPass) {
                  Navigator.pop(context); 
                  onSuccess(); 
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('❌ Λάθος κωδικός!'), backgroundColor: Colors.red),
                  );
                }
              },
              child: const Text('Επιβεβαίωση'),
            ),
          ],
        );
      },
    );
  }

  // --- LOGIC: PROCESS TEXT ---
  void _processText() {
    final text = _inputController.text.trim();
    if (text.isEmpty) {
      setState(() => _outputController.text = '');
      return;
    }

    if (_currentOperation == 'Κρυπτογράφηση') {
      _verifyPasswordAndExecute(
        isEncrypting: true,
        onSuccess: () {
          final result = _cryptoService.encryptText(text);
          setState(() => _outputController.text = result);
        }
      );
    } else {
      _verifyPasswordAndExecute(
        isEncrypting: false,
        onSuccess: () {
          final result = _cryptoService.decryptText(text);
          setState(() => _outputController.text = result);
        }
      );
    }
  }

  // --- LOGIC: COPY TO CLIPBOARD ---
  void _copyToClipboard(String text) {
    if (text.isEmpty) return;
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('✅ Το κείμενο αντιγράφηκε!'), duration: Duration(seconds: 2)),
    );
  }

  // --- UI: SETTINGS DIALOG (Launcher) ---
  void _showSettingsDialog() {
    final nameController = TextEditingController(text: _launcherAppName);
    String tempIconKey = _currentSelectedIconKey;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateSB) {
            return AlertDialog(
              title: const Text('Ρυθμίσεις Εμφάνισης'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Όνομα Εφαρμογής:', style: TextStyle(fontWeight: FontWeight.bold)),
                    TextField(controller: nameController),
                    const SizedBox(height: 20),
                    const Text('Εικονίδιο:', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 15,
                      children: availableLauncherIcons.entries.map((entry) {
                        final isSelected = tempIconKey == entry.key;
                        return GestureDetector(
                          onTap: () => setStateSB(() => tempIconKey = entry.key),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: isSelected 
                                  ? Theme.of(context).colorScheme.primary.withOpacity(0.2) 
                                  : Colors.transparent,
                              border: Border.all(
                                color: isSelected ? Theme.of(context).colorScheme.primary : Colors.grey,
                                width: 2,
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              entry.value, 
                              size: 32,
                              color: isSelected ? Theme.of(context).colorScheme.primary : Colors.grey,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Ακύρωση')),
                ElevatedButton(
                  onPressed: () {
                    if (nameController.text.isNotEmpty) {
                      _savePreferences(nameController.text.trim(), tempIconKey);
                    }
                    Navigator.pop(context);
                  },
                  child: const Text('Αποθήκευση'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // --- UI: BUILD ---
  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    final surfaceColor = Theme.of(context).colorScheme.surface;
    final onSurfaceColor = Theme.of(context).colorScheme.onSurface;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              
              // 1. HEADER
              Row(
                children: [
                  Icon(availableLauncherIcons[_currentSelectedIconKey], size: 32, color: primaryColor),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _launcherAppName,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.settings),
                    onPressed: _showSettingsDialog,
                  ),
                ],
              ),
              const SizedBox(height: 25),

              // 2. SEGMENTED BUTTON
              SegmentedButton<String>(
                style: ButtonStyle(
                  shape: MaterialStateProperty.all(RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  padding: MaterialStateProperty.all(const EdgeInsets.symmetric(vertical: 12)),
                  backgroundColor: MaterialStateProperty.resolveWith<Color>((states) {
                    if (states.contains(MaterialState.selected)) return primaryColor;
                    return surfaceColor;
                  }),
                  foregroundColor: MaterialStateProperty.resolveWith<Color>((states) {
                    if (states.contains(MaterialState.selected)) return Colors.white;
                    return onSurfaceColor;
                  }),
                ),
                segments: const [
                  ButtonSegment(value: 'Κρυπτογράφηση', icon: Icon(Icons.lock_outline), label: Text('Κρυπτογράφηση')),
                  ButtonSegment(value: 'Αποκρυπτογράφηση', icon: Icon(Icons.lock_open), label: Text('Αποκρυπτογράφηση')),
                ],
                selected: {_currentOperation},
                onSelectionChanged: (newSelection) {
                  setState(() {
                    _currentOperation = newSelection.first;
                    _inputController.clear();
                    _outputController.clear();
                  });
                },
              ),
              const SizedBox(height: 25),

              // 3. INPUT FIELD
              TextField(
                controller: _inputController,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: _currentOperation == 'Κρυπτογράφηση' 
                      ? 'Αρχικό Κείμενο (Απαιτείται Κωδικός)' 
                      : 'Κρυπτογραφημένο Κείμενο (Απαιτείται Κωδικός)',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 15),

              // 4. ACTION BUTTON
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _processText,
                  icon: Icon(_currentOperation == 'Κρυπτογράφηση' ? Icons.vpn_key : Icons.lock_open),
                  label: Text(
                    _currentOperation, 
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)
                  ),
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    backgroundColor: primaryColor.withOpacity(0.1),
                    foregroundColor: primaryColor,
                    elevation: 0,
                  ),
                ),
              ),
              
              const SizedBox(height: 30),
              const Divider(),
              const SizedBox(height: 10),

              // 5. OUTPUT
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Αποτέλεσμα:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  if (_outputController.text.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.content_copy, size: 20),
                      onPressed: () => _copyToClipboard(_outputController.text),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).brightness == Brightness.dark ? Colors.grey.shade900 : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.withOpacity(0.3)),
                ),
                child: SelectableText(
                  _outputController.text.isEmpty ? 'Εδώ θα εμφανιστεί το αποτέλεσμα...' : _outputController.text,
                  style: TextStyle(
                    color: _outputController.text.isEmpty ? Colors.grey : onSurfaceColor,
                    fontSize: 15,
                    fontFamily: 'Courier',
                  ),
                ),
              ),

              const SizedBox(height: 15),

              if (_outputController.text.isNotEmpty && !_outputController.text.startsWith('❌'))
                SizedBox(
                  height: 50,
                  child: FilledButton.icon(
                    onPressed: () => _copyToClipboard(_outputController.text),
                    icon: const Icon(Icons.copy),
                    label: const Text('Αντιγραφή Αποτελέσματος'),
                    style: FilledButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}