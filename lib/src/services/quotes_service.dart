import 'package:bingo_app/src/models/qoute_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:bingo_app/src/models/category_model.dart';
import 'dart:math';

class QuoteService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get all active categories
  Future<List<QuoteCategory>> getActiveCategories() async {
    try {
      final snapshot = await _firestore
          .collection('quote_categories')
          .where('isActive', isEqualTo: true)
          .orderBy('order')
          .get();

      return snapshot.docs
          .map((doc) => QuoteCategory.fromFirestore(doc))
          .toList();
    } catch (e) {
      print('Error fetching categories: $e');
      return [];
    }
  }

  // Stream categories for real-time updates
  Stream<List<QuoteCategory>> streamActiveCategories() {
    return _firestore
        .collection('quote_categories')
        .where('isActive', isEqualTo: true)
        .orderBy('order')
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) => QuoteCategory.fromFirestore(doc))
        .toList());
  }

  // Get random unviewed quote for a category
  Future<Quote?> getRandomUnviewedQuote(
      String userId,
      List<String> viewedQuoteIds,
      String categoryId,
      ) async {
    try {
      final querySnapshot = await _firestore
          .collection('quotes')
          .where('isActive', isEqualTo: true)
          .where('categoryId', isEqualTo: categoryId)
          .get();

      if (querySnapshot.docs.isEmpty) return null;

      final unviewedDocs = querySnapshot.docs
          .where((doc) => !viewedQuoteIds.contains(doc.id))
          .toList();

      if (unviewedDocs.isEmpty) return null;

      final randomDoc = unviewedDocs[Random().nextInt(unviewedDocs.length)];
      return Quote.fromFirestore(randomDoc);
    } catch (e) {
      print('Error fetching quote: $e');
      return null;
    }
  }

  // Mark quote as viewed
  Future<void> markQuoteAsViewed(String userId, String quoteId) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'viewedQuoteIds': FieldValue.arrayUnion([quoteId])
      });
    } catch (e) {
      print('Error marking quote as viewed: $e');
    }
  }

  // Get total active quotes for a category
  Future<int> getTotalActiveQuotes(String categoryId) async {
    final snapshot = await _firestore
        .collection('quotes')
        .where('isActive', isEqualTo: true)
        .where('categoryId', isEqualTo: categoryId)
        .count()
        .get();
    return snapshot.count ?? 0;
  }

  // ADMIN: Create new category
  Future<void> createCategory(QuoteCategory category) async {
    await _firestore.collection('quote_categories').add(category.toFirestore());
  }

  // ADMIN: Update category
  Future<void> updateCategory(String categoryId, Map<String, dynamic> data) async {
    await _firestore.collection('quote_categories').doc(categoryId).update(data);
  }

  // ADMIN: Delete category (soft delete)
  Future<void> deleteCategory(String categoryId) async {
    await _firestore.collection('quote_categories').doc(categoryId).update({
      'isActive': false,
    });
  }

  // ADMIN: Get all categories (including inactive)
  Future<List<QuoteCategory>> getAllCategories() async {
    final snapshot = await _firestore
        .collection('quote_categories')
        .orderBy('order')
        .get();
    return snapshot.docs
        .map((doc) => QuoteCategory.fromFirestore(doc))
        .toList();
  }

  // ADMIN/USER: Add new quote
  Future<String> addQuote(Quote quote) async {
    final docRef = await _firestore.collection('quotes').add(quote.toFirestore());
    return docRef.id;
  }

  // ADMIN: Update quote
  Future<void> updateQuote(String quoteId, Map<String, dynamic> data) async {
    await _firestore.collection('quotes').doc(quoteId).update(data);
  }

  // ADMIN: Delete quote (soft delete)
  Future<void> deleteQuote(String quoteId) async {
    await _firestore.collection('quotes').doc(quoteId).update({
      'isActive': false,
      'deactivatedAt': Timestamp.now(),
    });
  }

  // ADMIN: Get all quotes for a category
  Stream<List<Quote>> streamQuotesByCategory(String categoryId) {
    return _firestore
        .collection('quotes')
        .where('categoryId', isEqualTo: categoryId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) => Quote.fromFirestore(doc))
        .toList());
  }

  // ADMIN: Get all quotes
  Stream<List<Quote>> streamAllQuotes() {
    return _firestore
        .collection('quotes')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) => Quote.fromFirestore(doc))
        .toList());
  }

  // Get quote statistics
  Future<Map<String, dynamic>> getQuoteStats() async {
    final quotesSnapshot = await _firestore.collection('quotes').get();
    final activeQuotes = quotesSnapshot.docs.where((doc) =>
    (doc.data()['isActive'] ?? false) == true).length;

    final categoriesSnapshot = await _firestore
        .collection('quote_categories')
        .where('isActive', isEqualTo: true)
        .get();

    return {
      'totalQuotes': quotesSnapshot.docs.length,
      'activeQuotes': activeQuotes,
      'totalCategories': categoriesSnapshot.docs.length,
    };
  }
}