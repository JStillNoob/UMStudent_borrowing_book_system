import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/GmailAuthService.dart';
import 'book_detail_page.dart';

class GenreBooksPage extends StatefulWidget {
  final String genre;

  const GenreBooksPage({super.key, required this.genre});

  @override
  State<GenreBooksPage> createState() => _GenreBooksPageState();
}

class _GenreBooksPageState extends State<GenreBooksPage> {
  final GmailAuthService _authService = GmailAuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  Widget build(BuildContext context) {
    final currentUserId = _authService.currentUser?.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2D2D2D),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: Colors.white,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.genre,
          style: GoogleFonts.roboto(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      body: _buildBooksList(currentUserId),
    );
  }

  Widget _buildBooksList(String? currentUserId) {
    // For guests, just show all books in this genre
    if (currentUserId == null) {
      return StreamBuilder<QuerySnapshot>(
        stream: _firestore.collection('books').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error: ${snapshot.error}',
                style: GoogleFonts.roboto(color: Colors.red),
              ),
            );
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return _buildEmptyState();
          }

          // Filter books by genre only for guests (exclude banned books)
          final filteredBooks = snapshot.data!.docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final genres = _getGenresList(data);
            final isBanned = data['isBanned'] ?? false;
            return genres.contains(widget.genre) && !isBanned;
          }).toList();

          if (filteredBooks.isEmpty) {
            return _buildEmptyState();
          }

          return _buildBooksGrid(filteredBooks);
        },
      );
    }

    // For logged-in users, filter out their books and borrowed books
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('borrow_requests')
          .where('borrowerId', isEqualTo: currentUserId)
          .where('status', whereIn: ['pending', 'approved', 'handed_over'])
          .snapshots(),
      builder: (context, borrowSnapshot) {
        final Set<String> borrowedBookIds = {};
        if (borrowSnapshot.hasData) {
          for (var doc in borrowSnapshot.data!.docs) {
            final data = doc.data() as Map<String, dynamic>;
            final bookId = data['bookId'] as String?;
            if (bookId != null) {
              borrowedBookIds.add(bookId);
            }
          }
        }

        return StreamBuilder<QuerySnapshot>(
          stream: _firestore.collection('books').snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting ||
                borrowSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(
                child: Text(
                  'Error: ${snapshot.error}',
                  style: GoogleFonts.roboto(color: Colors.red),
                ),
              );
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return _buildEmptyState();
            }

            // Filter books by genre and exclude user's own books, borrowed books, and banned books
            final filteredBooks = snapshot.data!.docs.where((doc) {
              final data = doc.data() as Map<String, dynamic>;
              final genres = _getGenresList(data);
              final isBanned = data['isBanned'] ?? false;
              return data['userId'] != currentUserId &&
                  !borrowedBookIds.contains(doc.id) &&
                  genres.contains(widget.genre) &&
                  !isBanned;
            }).toList();

            if (filteredBooks.isEmpty) {
              return _buildEmptyState();
            }

            return _buildBooksGrid(filteredBooks);
          },
        );
      },
    );
  }

  Widget _buildBooksGrid(List<QueryDocumentSnapshot> filteredBooks) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Results count
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(
              '${filteredBooks.length} book${filteredBooks.length > 1 ? 's' : ''} found',
              style: GoogleFonts.roboto(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
            ),
          ),
          // Grid of books
          Expanded(
            child: GridView.builder(
              physics: const BouncingScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                childAspectRatio: 0.52,
                crossAxisSpacing: 12,
                mainAxisSpacing: 16,
              ),
              itemCount: filteredBooks.length,
              itemBuilder: (context, index) {
                final book = filteredBooks[index];
                final data = book.data() as Map<String, dynamic>;
                return _buildBookGridItem(
                  bookId: book.id,
                  title: data['title'] ?? '',
                  author: data['author'] ?? '',
                  imageUrl: data['imageUrl'] ?? '',
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.menu_book_outlined, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            'No books found',
            style: GoogleFonts.roboto(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'No ${widget.genre} books available right now',
            style: GoogleFonts.roboto(
              fontSize: 14,
              color: Colors.grey.shade400,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookGridItem({
    required String bookId,
    required String title,
    required String author,
    required String imageUrl,
  }) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => BookDetailPage(bookId: bookId),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Book Cover
            Expanded(
              flex: 4,
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: imageUrl.isNotEmpty
                      ? Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Center(
                              child: Icon(
                                Icons.menu_book,
                                size: 32,
                                color: Colors.grey.shade400,
                              ),
                            );
                          },
                        )
                      : Center(
                          child: Icon(
                            Icons.menu_book,
                            size: 32,
                            color: Colors.grey.shade400,
                          ),
                        ),
                ),
              ),
            ),
            // Title and Author
            Expanded(
              flex: 1,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.roboto(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF2D2D2D),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      author,
                      style: GoogleFonts.roboto(
                        fontSize: 9,
                        color: Colors.grey.shade500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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

  List<String> _getGenresList(Map<String, dynamic> data) {
    final genreData = data['genres'] ?? data['genre'];
    if (genreData == null) return [];
    if (genreData is List) {
      return genreData.map((e) => e.toString()).toList();
    }
    if (genreData is String && genreData.isNotEmpty) {
      return [genreData];
    }
    return [];
  }
}
