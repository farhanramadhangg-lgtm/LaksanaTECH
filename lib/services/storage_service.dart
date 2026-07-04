import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/company_profile.dart';
import '../models/document.dart';

/// Penyimpanan lokal (shared_preferences) untuk profil perusahaan
/// dan riwayat dokumen.
class StorageService {
  static const _kProfile = 'company_profile_v1';
  static const _kDocs = 'saved_documents_v1';

  Future<CompanyProfile> loadProfile() async {
    final p = await SharedPreferences.getInstance();
    final s = p.getString(_kProfile);
    if (s == null) return CompanyProfile();
    try {
      return CompanyProfile.decode(s);
    } catch (_) {
      return CompanyProfile();
    }
  }

  Future<void> saveProfile(CompanyProfile profile) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kProfile, profile.encode());
  }

  Future<List<SavedDocument>> loadDocuments() async {
    final p = await SharedPreferences.getInstance();
    final s = p.getString(_kDocs);
    if (s == null) return [];
    try {
      final list = (jsonDecode(s) as List)
          .map((e) => SavedDocument.fromJson(e as Map<String, dynamic>))
          .toList();
      list.sort((a, b) => b.savedAtMillis.compareTo(a.savedAtMillis));
      return list;
    } catch (_) {
      return [];
    }
  }

  Future<void> saveDocument(SavedDocument doc) async {
    final docs = await loadDocuments();
    docs.removeWhere((d) => d.id == doc.id);
    docs.insert(0, doc);
    await _persist(docs);
  }

  Future<void> deleteDocument(String id) async {
    final docs = await loadDocuments();
    docs.removeWhere((d) => d.id == id);
    await _persist(docs);
  }

  Future<void> _persist(List<SavedDocument> docs) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
        _kDocs, jsonEncode(docs.map((e) => e.toJson()).toList()));
  }
}
