// lib/crypto_service.dart
import 'package:encrypt/encrypt.dart';
import 'dart:typed_data';

class CryptoService {
  // Ελέγξτε ότι είναι ακριβώς 32 χαρακτήρες ΧΩΡΙΣ κενά (34 - 32 = 2 κενά)
  // Πιθανότατα έχετε ένα κενό στην αρχή ή/και ένα κενό στο τέλος!
  // ΔΙΟΡΘΩΜΕΝΟ:
  final String _secretKey = '01234567890123456789012345678901';

  late final Key _key;
  late final Encrypter _encrypter;

  CryptoService() {
    _key = Key.fromUtf8(_secretKey);

    // Έλεγχος: Εάν το μήκος δεν είναι 32, θα γίνει throw exception
    if (_key.length != 32) {
      // Αυτό το μήνυμα θα εμφανιστεί αν το κλειδί δεν είναι 32 bytes.
      throw Exception('Το μυστικό κλειδί πρέπει να έχει μήκος 32 bytes (256 bits). Βρέθηκε μήκος: ${_key.length} bytes.');
    }
    
    // Ορισμός του Encrypter με AES σε λειτουργία CBC
    _encrypter = Encrypter(AES(_key, mode: AESMode.cbc));
  }

  /// Κρυπτογραφεί το αρχικό κείμενο.
  /// Επιστρέφει ένα String που περιέχει το IV και το κρυπτογραφημένο κείμενο, χωρισμένα με '::'.
  String encryptText(String plaintext) {
    // Δημιουργία τυχαίου IV (16 bytes) για κάθε κρυπτογράφηση
    final iv = IV.fromSecureRandom(16); 
    
    // Κρυπτογράφηση του μηνύματος
    final encrypted = _encrypter.encrypt(plaintext, iv: iv);
    
    // Επιστρέφουμε το IV (Base64) + διαχωριστικό '::' + κρυπτογραφημένο κείμενο (Base64)
    return '${iv.base64}::${encrypted.base64}';
  }

  /// Αποκρυπτογραφεί το String που λάβαμε.
  String decryptText(String combinedCiphertext) {
    // Ελέγχουμε τη μορφή IV::Ciphertext
    if (!combinedCiphertext.contains('::')) {
      return 'Λάθος μορφή κρυπτογραφημένου κειμένου. (Χρειάζεται IV::Ciphertext)';
    }
    
    try {
      // Χωρίζουμε το IV από το κρυπτογραφημένο κείμενο
      final parts = combinedCiphertext.split('::');
      final ivBase64 = parts[0];
      final cipherBase64 = parts[1];

      // Μετατροπή των Base64 strings πίσω σε IV και Encrypted objects
      final iv = IV.fromBase64(ivBase64);
      final encrypted = Encrypted.fromBase64(cipherBase64);
      
      // Αποκρυπτογράφηση
      final decrypted = _encrypter.decrypt(encrypted, iv: iv);
      
      return decrypted;
    } catch (e) {
      // Εάν η αποκρυπτογράφηση αποτύχει (π.χ. λάθος κλειδί ή καταστροφή δεδομένων)
      print('Σφάλμα αποκρυπτογράφησης: $e');
      return '❌ Αδυναμία αποκρυπτογράφησης. Βεβαιωθείτε ότι το κλειδί και το μήνυμα είναι σωστά.';
    }
  }
}