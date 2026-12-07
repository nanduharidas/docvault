import 'package:docvault/models/document_item.dart';
import 'package:docvault/services/database_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final today = DateTime(2026, 12, 7);

  DocumentItem makeDoc({
    int? id,
    required String title,
    DateTime? expiryDate,
    bool isPinned = false,
    DateTime? createdAt,
  }) {
    return DocumentItem(
      id: id,
      title: title,
      category: DocumentCategory.vehicle,
      docType: 'Pollution (PUC)',
      refNumber: 'KL-11-AB-1234',
      filePath: '/vault/sample.pdf',
      fileType: 'pdf',
      expiryDate: expiryDate,
      reminderDays: 15,
      isPinned: isPinned,
      createdAt: createdAt ?? today,
    );
  }

  group('DocumentItem expiry status logic', () {
    test('marks past dates as expired', () {
      final doc = makeDoc(
        title: 'Old Policy',
        expiryDate: DateTime(2026, 12, 6),
      );
      expect(doc.expiryStatus(today), ExpiryStatus.expired);
      expect(doc.statusLabel(today), 'Expired');
    });

    test('marks dates within 30 days as expiringSoon', () {
      final docToday = makeDoc(title: 'Due Today', expiryDate: today);
      expect(docToday.expiryStatus(today), ExpiryStatus.expiringSoon);
      expect(docToday.statusLabel(today), 'Expires today');

      final doc14d = makeDoc(
        title: 'Honda Activa PUC',
        expiryDate: DateTime(2026, 12, 21),
      );
      expect(doc14d.expiryStatus(today), ExpiryStatus.expiringSoon);
      expect(doc14d.statusLabel(today), 'Expires in 14d');

      final doc30d = makeDoc(
        title: 'Edge 30d',
        expiryDate: today.add(const Duration(days: 30)),
      );
      expect(doc30d.expiryStatus(today), ExpiryStatus.expiringSoon);
    });

    test('marks dates beyond 30 days as valid with grouped day count', () {
      final doc = makeDoc(
        title: 'Driving Licence',
        expiryDate: today.add(const Duration(days: 1240)),
      );
      expect(doc.expiryStatus(today), ExpiryStatus.valid);
      expect(doc.statusLabel(today), 'Valid · 1,240d left');
    });

    test('marks null expiry as none', () {
      final doc = makeDoc(title: 'Class 12 Marks Card');
      expect(doc.expiryStatus(today), ExpiryStatus.none);
      expect(doc.statusLabel(today), isNull);
    });
  });

  group('DatabaseService urgency sorting', () {
    test('places expired and expiringSoon items at the top', () {
      final validDoc = makeDoc(
        id: 1,
        title: 'Valid Doc',
        expiryDate: today.add(const Duration(days: 210)),
        isPinned: true,
      );
      final noneDoc = makeDoc(
        id: 2,
        title: 'No Expiry',
        isPinned: true,
      );
      final expiredDoc = makeDoc(
        id: 3,
        title: 'Expired Policy',
        expiryDate: today.subtract(const Duration(days: 5)),
      );
      final expiringSoonDoc = makeDoc(
        id: 4,
        title: 'Expiring PUC',
        expiryDate: today.add(const Duration(days: 14)),
      );

      final sorted = DatabaseService.sortDocumentsByUrgency(
        [validDoc, noneDoc, expiredDoc, expiringSoonDoc],
        today,
      );

      expect(
        sorted.map((d) => d.title).toList(),
        ['Expired Policy', 'Expiring PUC', 'Valid Doc', 'No Expiry'],
      );
    });
  });
}
