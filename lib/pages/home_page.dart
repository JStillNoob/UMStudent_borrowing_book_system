import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/GmailAuthService.dart';
import 'profile_page.dart';
import 'book_detail_page.dart';
import 'genre_books_page.dart';
import 'login_page_usingGmail.dart';

class HomePage extends StatefulWidget {
  final bool isGuest;

  const HomePage({super.key, this.isGuest = false});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final GmailAuthService _authService = GmailAuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  // Genre list with icons
  final List<Map<String, dynamic>> _genres = [
    {'name': 'Fiction', 'icon': Icons.auto_stories},
    {'name': 'Non-Fiction', 'icon': Icons.menu_book},
    {'name': 'Mystery', 'icon': Icons.search},
    {'name': 'Thriller', 'icon': Icons.flash_on},
    {'name': 'Romance', 'icon': Icons.favorite},
    {'name': 'Science Fiction', 'icon': Icons.rocket_launch},
    {'name': 'Fantasy', 'icon': Icons.castle},
    {'name': 'Horror', 'icon': Icons.nights_stay},
    {'name': 'Biography', 'icon': Icons.person},
    {'name': 'History', 'icon': Icons.history_edu},
    {'name': 'Self-Help', 'icon': Icons.psychology},
    {'name': 'Business', 'icon': Icons.business},
    {'name': 'Education', 'icon': Icons.school},
    {'name': 'Children\'s', 'icon': Icons.child_care},
    {'name': 'Young Adult', 'icon': Icons.groups},
    {'name': 'Poetry', 'icon': Icons.format_quote},
    {'name': 'Drama', 'icon': Icons.theater_comedy},
    {'name': 'Comedy', 'icon': Icons.sentiment_very_satisfied},
    {'name': 'Adventure', 'icon': Icons.explore},
    {'name': 'Crime', 'icon': Icons.local_police},
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showSignInModal() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Color(0xFF2D2D2D),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.lock_outline,
                  color: Colors.white,
                  size: 32,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Sign In Required',
                style: GoogleFonts.roboto(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF2D2D2D),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Please sign in to access your profile and connect with other book lovers.',
                style: GoogleFonts.roboto(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const LoginPageUsingGmail(),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2D2D2D),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'Sign In',
                    style: GoogleFonts.roboto(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Cancel',
                  style: GoogleFonts.roboto(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = _authService.currentUser?.uid;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 45, 45, 45),
        elevation: 0,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.menu_book_outlined, color: Colors.white, size: 24),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                'BookLink',
                style: GoogleFonts.roboto(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.person, color: Colors.white),
            onPressed: () {
              if (widget.isGuest) {
                _showSignInModal();
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ProfilePage()),
                );
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).padding.bottom + 100,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Search Bar
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value.toLowerCase().trim();
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Search books by title or author...',
                    hintStyle: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 14,
                    ),
                    prefixIcon: const Icon(Icons.search, color: Colors.grey),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: Icon(
                              Icons.clear,
                              color: Colors.grey.shade600,
                            ),
                            onPressed: () {
                              setState(() {
                                _searchController.clear();
                                _searchQuery = '';
                              });
                            },
                          )
                        : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                ),
              ),
            ),
            // Books by Genre Sections (includes Genre Menu)
            // For guests (currentUserId == null), show all books
            // For logged-in users, filter out their own books and borrowed books
            _buildBooksByGenreSection(currentUserId),
          ],
        ),
      ),
    );
  }

  Widget _buildBooksByGenreSection(String? currentUserId) {
    // If guest, just show all books (no borrow filtering needed)
    if (currentUserId == null) {
      return StreamBuilder<QuerySnapshot>(
        stream: _firestore.collection('books').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32.0),
                child: CircularProgressIndicator(),
              ),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Text(
                  'Error: ${snapshot.error}',
                  style: GoogleFonts.roboto(color: Colors.red),
                ),
              ),
            );
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32.0),
                child: Text('No books available'),
              ),
            );
          }

          // Filter by search query, valid genres, and not banned
          final allBooks = snapshot.data!.docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final hasGenres = _hasValidGenres(data);
            final isBanned = data['isBanned'] ?? false;

            bool matchesSearch = true;
            if (_searchQuery.isNotEmpty) {
              final title = (data['title'] ?? '').toString().toLowerCase();
              final author = (data['author'] ?? '').toString().toLowerCase();
              matchesSearch =
                  title.contains(_searchQuery) || author.contains(_searchQuery);
            }

            return hasGenres && matchesSearch && !isBanned;
          }).toList();

          if (allBooks.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32.0),
                child: Text('No books available'),
              ),
            );
          }

          return _buildGenreSections(allBooks);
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
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(32.0),
                  child: CircularProgressIndicator(),
                ),
              );
            }

            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: Text(
                    'Error: ${snapshot.error}',
                    style: GoogleFonts.roboto(color: Colors.red),
                  ),
                ),
              );
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(32.0),
                  child: Text('No books available'),
                ),
              );
            }

            // Filter out current user's books, borrowed books, and banned books
            final otherUsersBooks = snapshot.data!.docs.where((doc) {
              final data = doc.data() as Map<String, dynamic>;
              final hasGenres = _hasValidGenres(data);
              final isBanned = data['isBanned'] ?? false;

              bool matchesSearch = true;
              if (_searchQuery.isNotEmpty) {
                final title = (data['title'] ?? '').toString().toLowerCase();
                final author = (data['author'] ?? '').toString().toLowerCase();
                matchesSearch =
                    title.contains(_searchQuery) ||
                    author.contains(_searchQuery);
              }

              return data['userId'] != currentUserId &&
                  !borrowedBookIds.contains(doc.id) &&
                  hasGenres &&
                  matchesSearch &&
                  !isBanned;
            }).toList();

            if (otherUsersBooks.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(32.0),
                  child: Text('No books from other users available'),
                ),
              );
            }

            return _buildGenreSections(otherUsersBooks);
          },
        );
      },
    );
  }

  Widget _buildGenreSections(List<QueryDocumentSnapshot> books) {
    // Group books by genre
    final Map<String, List<QueryDocumentSnapshot>> booksByGenre = {};
    for (var book in books) {
      final data = book.data() as Map<String, dynamic>;
      final genres = _getGenresList(data);
      for (var genre in genres) {
        if (!booksByGenre.containsKey(genre)) {
          booksByGenre[genre] = [];
        }
        booksByGenre[genre]!.add(book);
      }
    }

    // Filter _genres to only show genres that have books
    final availableGenres = _genres.where((genre) {
      return booksByGenre.containsKey(genre['name']);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Genre Menu - Only show genres with available books
        if (availableGenres.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Browse by Genre',
                  style: GoogleFonts.roboto(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF2D2D2D),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 40,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: availableGenres.length,
                    itemBuilder: (context, index) {
                      final genre = availableGenres[index];
                      return GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  GenreBooksPage(genre: genre['name']),
                            ),
                          );
                        },
                        child: Container(
                          margin: const EdgeInsets.only(right: 10),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2D2D2D),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                genre['icon'],
                                color: Colors.white,
                                size: 16,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                genre['name'],
                                style: GoogleFonts.roboto(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        // Genre Sections
        ...booksByGenre.entries.map((entry) {
          final genre = entry.key;
          final genreBooks = entry.value;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Genre Section Header
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 8.0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      genre,
                      style: GoogleFonts.roboto(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => GenreBooksPage(genre: genre),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'See All',
                              style: GoogleFonts.roboto(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey.shade700,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.arrow_forward_ios,
                              color: Colors.grey.shade600,
                              size: 14,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // Books List for this Genre
              SizedBox(
                height: 340,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  itemCount: genreBooks.length,
                  itemBuilder: (context, index) {
                    final book = genreBooks[index];
                    final data = book.data() as Map<String, dynamic>;
                    return GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                BookDetailPage(bookId: book.id),
                          ),
                        );
                      },
                      child: _buildBookCard(
                        title: data['title'] ?? '',
                        author: data['author'] ?? '',
                        imageUrl: data['imageUrl'] ?? '',
                        bookId: book.id,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),
            ],
          );
        }),
      ],
    );
  }

  Widget _buildBookCard({
    required String title,
    required String author,
    required String imageUrl,
    required String bookId,
  }) {
    return Container(
      width: 200,
      margin: const EdgeInsets.only(right: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade300,
            blurRadius: 8,
            offset: const Offset(0, 2),
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Book Cover
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
            child: Container(
              height: 260,
              width: 184,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(8),
              ),
              child: imageUrl.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Center(
                            child: Icon(
                              Icons.menu_book,
                              size: 70,
                              color: Colors.grey.shade600,
                            ),
                          );
                        },
                      ),
                    )
                  : Center(
                      child: Icon(
                        Icons.menu_book,
                        size: 70,
                        color: Colors.grey.shade600,
                      ),
                    ),
            ),
          ),
          // Title Section
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Center(
              child: Text(
                title,
                style: GoogleFonts.roboto(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Helper to check if book has valid genres
  bool _hasValidGenres(Map<String, dynamic> data) {
    final genreData = data['genres'] ?? data['genre'];
    if (genreData == null) return false;
    if (genreData is List) {
      return genreData.isNotEmpty;
    }
    if (genreData is String) {
      return genreData.isNotEmpty;
    }
    return false;
  }

  // Helper to get genres as a list (supports both old string and new list format)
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
