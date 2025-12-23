import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';

import '../services/GmailAuthService.dart';
import '../services/cloudinary_service.dart';
import 'owner_book_detail_page.dart';
import 'profile_page.dart';

class BooksPage extends StatefulWidget {
  const BooksPage({super.key});

  @override
  State<BooksPage> createState() => _BooksPageState();
}

class _BooksPageState extends State<BooksPage> {
  final GmailAuthService _authService = GmailAuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  Widget build(BuildContext context) {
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
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfilePage()),
              );
            },
          ),
        ],
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 100),
        child: FloatingActionButton(
          onPressed: () {
            _showAddBookDialog(context);
          },
          backgroundColor: const Color.fromARGB(255, 45, 45, 45),
          child: const Icon(Icons.add, color: Colors.white),
        ),
      ),
      body: _authService.currentUser?.uid == null
          ? Center(
              child: Text(
                'Please log in to view your books',
                style: GoogleFonts.roboto(color: Colors.grey.shade600),
              ),
            )
          : StreamBuilder<QuerySnapshot>(
              stream: _firestore
                  .collection('books')
                  .where('userId', isEqualTo: _authService.currentUser!.uid)
                  .snapshots(),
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
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.menu_book_outlined,
                          size: 64,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No books yet',
                          style: GoogleFonts.roboto(
                            fontSize: 18,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Tap the + button to add a book',
                          style: GoogleFonts.roboto(
                            fontSize: 14,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                // Sort documents by createdAt in descending order (newest first)
                final sortedDocs = snapshot.data!.docs.toList()
                  ..sort((a, b) {
                    final aData = a.data() as Map<String, dynamic>;
                    final bData = b.data() as Map<String, dynamic>;
                    final aTime = aData['createdAt'] as Timestamp?;
                    final bTime = bData['createdAt'] as Timestamp?;
                    if (aTime == null && bTime == null) return 0;
                    if (aTime == null) return 1;
                    if (bTime == null) return -1;
                    return bTime.compareTo(aTime); // descending order
                  });

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: sortedDocs.length,
                  itemBuilder: (context, index) {
                    final book = sortedDocs[index];
                    final data = book.data() as Map<String, dynamic>;

                    return _buildBookCard(
                      bookId: book.id,
                      imageUrl: data['imageUrl'] ?? '',
                      title: data['title'] ?? '',
                      author: data['author'] ?? '',
                      genres: _getGenresList(data),
                      blurb: data['blurb'] ?? '',
                      publishDate: data['publishDate'] ?? '',
                    );
                  },
                );
              },
            ),
    );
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

  Widget _buildBookCard({
    required String bookId,
    required String imageUrl,
    required String title,
    required String author,
    required List<String> genres,
    required String blurb,
    required String publishDate,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.15),
            offset: const Offset(0, 8),
            blurRadius: 24,
            spreadRadius: 0,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => OwnerBookDetailPage(bookId: bookId),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // BOOK COVER (Left Side)
                Hero(
                  tag: bookId,
                  child: Container(
                    width: 85,
                    height: 125,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          offset: const Offset(2, 4),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: imageUrl.isNotEmpty
                          ? Image.network(
                              imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  color: Colors.grey.shade200,
                                  child: Icon(
                                    Icons.broken_image,
                                    color: Colors.grey.shade400,
                                  ),
                                );
                              },
                            )
                          : Container(
                              color: const Color(0xFF2D2D2D),
                              child: const Icon(
                                Icons.menu_book,
                                color: Colors.white54,
                                size: 30,
                              ),
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),

                // DETAILS (Right Side)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header: Title and Delete Button
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: GoogleFonts.roboto(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF2D2D2D),
                                height: 1.2,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          GestureDetector(
                            onTap: () => _deleteBook(bookId),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.red.withOpacity(0.05),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.delete_outline_rounded,
                                color: Colors.redAccent,
                                size: 20,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),

                      // Author
                      Row(
                        children: [
                          const Icon(
                            Icons.person_outline,
                            size: 14,
                            color: Colors.grey,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              author,
                              style: GoogleFonts.roboto(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: Colors.grey.shade700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      // Publish Date
                      if (publishDate.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.calendar_today_outlined,
                                size: 12,
                                color: Colors.grey,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                publishDate,
                                style: GoogleFonts.roboto(
                                  fontSize: 12,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ),
                        ),

                      // Genres wrapped in sleek pills
                      if (genres.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: genres.take(3).map((genre) {
                              // Only show top 3 to keep card clean
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFF2D2D2D,
                                  ).withOpacity(0.08),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  genre.toUpperCase(),
                                  style: GoogleFonts.roboto(
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF2D2D2D),
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),

                      // Blurb
                      if (blurb.isNotEmpty)
                        Text(
                          blurb,
                          style: GoogleFonts.roboto(
                            fontSize: 13,
                            color: Colors.grey.shade600,
                            height: 1.4,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showAddBookDialog(BuildContext context) {
    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController();
    final authorController = TextEditingController();
    final blurbController = TextEditingController();

    final cloudinaryService = CloudinaryService();
    final imagePicker = ImagePicker();

    List<String> selectedGenres = [];
    List<String> customGenres = [];
    final customGenreController = TextEditingController();
    bool isLoading = false;
    XFile? selectedImage;
    String? uploadedImageUrl;

    // Publish date dropdowns
    String? selectedMonth;
    String? selectedDay;
    String? selectedYear;

    final List<String> months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    final List<String> days = List.generate(
      31,
      (i) => (i + 1).toString().padLeft(2, '0'),
    );
    final List<String> years = List.generate(
      150,
      (i) => (DateTime.now().year - i).toString(),
    );

    final List<String> genres = [
      'Fiction',
      'Non-Fiction',
      'Mystery',
      'Thriller',
      'Romance',
      'Science Fiction',
      'Fantasy',
      'Horror',
      'Biography',
      'History',
      'Self-Help',
      'Business',
      'Education',
      'Children\'s',
      'Young Adult',
      'Poetry',
      'Drama',
      'Comedy',
      'Adventure',
      'Crime',
      'Other',
    ];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            'Add New Book',
            style: GoogleFonts.roboto(fontWeight: FontWeight.bold),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Image Picker Section
                    Container(
                      height: 200,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                        color: Colors.grey.shade50,
                      ),
                      child: selectedImage != null
                          ? Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: FutureBuilder<Uint8List>(
                                    future: selectedImage!.readAsBytes(),
                                    builder: (context, snapshot) {
                                      if (snapshot.hasData) {
                                        return Image.memory(
                                          snapshot.data!,
                                          fit: BoxFit.cover,
                                          width: double.infinity,
                                          height: double.infinity,
                                        );
                                      }
                                      return const Center(
                                        child: CircularProgressIndicator(),
                                      );
                                    },
                                  ),
                                ),
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: IconButton(
                                    icon: const Icon(
                                      Icons.close,
                                      color: Colors.white,
                                    ),
                                    onPressed: () {
                                      setDialogState(() {
                                        selectedImage = null;
                                        uploadedImageUrl = null;
                                      });
                                    },
                                    style: IconButton.styleFrom(
                                      backgroundColor: Colors.black54,
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.image,
                                  size: 60,
                                  color: Colors.grey.shade400,
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    ElevatedButton.icon(
                                      onPressed: () async {
                                        final image = await imagePicker
                                            .pickImage(
                                              source: ImageSource.camera,
                                            );
                                        if (image != null) {
                                          setDialogState(() {
                                            selectedImage = image;
                                          });
                                        }
                                      },
                                      icon: const Icon(Icons.camera_alt),
                                      label: Text(
                                        'Camera',
                                        style: GoogleFonts.roboto(),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.black,
                                        foregroundColor: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    ElevatedButton.icon(
                                      onPressed: () async {
                                        final image = await imagePicker
                                            .pickImage(
                                              source: ImageSource.gallery,
                                            );
                                        if (image != null) {
                                          setDialogState(() {
                                            selectedImage = image;
                                          });
                                        }
                                      },
                                      icon: const Icon(Icons.photo_library),
                                      label: Text(
                                        'Gallery',
                                        style: GoogleFonts.roboto(),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.black,
                                        foregroundColor: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                    ),
                    const SizedBox(height: 16),
                    // Book Title
                    TextFormField(
                      controller: titleController,
                      decoration: InputDecoration(
                        labelText: 'Book Title',
                        hintText: 'Enter book title',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        prefixIcon: const Icon(Icons.menu_book),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter book title';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    // Author
                    TextFormField(
                      controller: authorController,
                      decoration: InputDecoration(
                        labelText: 'Author',
                        hintText: 'Enter author name',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        prefixIcon: const Icon(Icons.person),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter author name';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    // Genre Multi-Select
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Genres (select one or more)',
                          style: GoogleFonts.roboto(
                            fontSize: 14,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.shade300),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: genres.map((genre) {
                              final isSelected = selectedGenres.contains(genre);
                              return FilterChip(
                                label: Text(
                                  genre,
                                  style: GoogleFonts.roboto(
                                    fontSize: 12,
                                    color: isSelected
                                        ? Colors.white
                                        : Colors.black87,
                                  ),
                                ),
                                selected: isSelected,
                                onSelected: (selected) {
                                  setDialogState(() {
                                    if (selected) {
                                      selectedGenres.add(genre);
                                    } else {
                                      selectedGenres.remove(genre);
                                      // If deselecting "Other", clear custom genres
                                      if (genre == 'Other') {
                                        customGenres.clear();
                                        customGenreController.clear();
                                      }
                                    }
                                  });
                                },
                                selectedColor: Colors.black,
                                checkmarkColor: Colors.white,
                                backgroundColor: Colors.grey.shade100,
                              );
                            }).toList(),
                          ),
                        ),
                        // Custom genre input when "Other" is selected
                        if (selectedGenres.contains('Other')) ...[
                          const SizedBox(height: 12),
                          Text(
                            'Add custom genres:',
                            style: GoogleFonts.roboto(
                              fontSize: 13,
                              color: Colors.grey.shade700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: customGenreController,
                                  decoration: InputDecoration(
                                    hintText: 'Enter custom genre',
                                    hintStyle: GoogleFonts.roboto(fontSize: 13),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    isDense: true,
                                  ),
                                  style: GoogleFonts.roboto(fontSize: 13),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                onPressed: () {
                                  final customGenre = customGenreController.text
                                      .trim();
                                  if (customGenre.isNotEmpty &&
                                      !customGenres.contains(customGenre) &&
                                      !genres.contains(customGenre)) {
                                    setDialogState(() {
                                      customGenres.add(customGenre);
                                      customGenreController.clear();
                                    });
                                  }
                                },
                                icon: const Icon(Icons.add_circle),
                                color: Colors.black,
                                tooltip: 'Add genre',
                              ),
                            ],
                          ),
                          if (customGenres.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: customGenres.map((genre) {
                                return Chip(
                                  label: Text(
                                    genre,
                                    style: GoogleFonts.roboto(
                                      fontSize: 12,
                                      color: Colors.white,
                                    ),
                                  ),
                                  backgroundColor: Colors.black,
                                  deleteIcon: const Icon(
                                    Icons.close,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                  onDeleted: () {
                                    setDialogState(() {
                                      customGenres.remove(genre);
                                    });
                                  },
                                );
                              }).toList(),
                            ),
                          ],
                        ],
                        if (selectedGenres.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              'Please select at least one genre',
                              style: GoogleFonts.roboto(
                                fontSize: 12,
                                color: Colors.red.shade700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Blurb
                    TextFormField(
                      controller: blurbController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Blurb',
                        hintText: 'Enter book blurb',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        prefixIcon: const Icon(Icons.description),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter book blurb';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    // Publish Date Dropdowns
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Publish Date',
                          style: GoogleFonts.roboto(
                            fontSize: 14,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            // Month Dropdown
                            Expanded(
                              flex: 3,
                              child: DropdownButtonFormField<String>(
                                value: selectedMonth,
                                decoration: InputDecoration(
                                  labelText: 'Month',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 14,
                                  ),
                                ),
                                items: months.map((month) {
                                  return DropdownMenuItem(
                                    value: month,
                                    child: Text(
                                      month,
                                      style: GoogleFonts.roboto(fontSize: 13),
                                    ),
                                  );
                                }).toList(),
                                onChanged: (value) {
                                  setDialogState(() {
                                    selectedMonth = value;
                                  });
                                },
                                validator: (value) {
                                  if (value == null) {
                                    return 'Required';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Day Dropdown
                            Expanded(
                              flex: 2,
                              child: DropdownButtonFormField<String>(
                                value: selectedDay,
                                decoration: InputDecoration(
                                  labelText: 'Day',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 14,
                                  ),
                                ),
                                items: days.map((day) {
                                  return DropdownMenuItem(
                                    value: day,
                                    child: Text(
                                      day,
                                      style: GoogleFonts.roboto(fontSize: 13),
                                    ),
                                  );
                                }).toList(),
                                onChanged: (value) {
                                  setDialogState(() {
                                    selectedDay = value;
                                  });
                                },
                                validator: (value) {
                                  if (value == null) {
                                    return 'Required';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Year Dropdown
                            Expanded(
                              flex: 2,
                              child: DropdownButtonFormField<String>(
                                value: selectedYear,
                                decoration: InputDecoration(
                                  labelText: 'Year',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 14,
                                  ),
                                ),
                                items: years.map((year) {
                                  return DropdownMenuItem(
                                    value: year,
                                    child: Text(
                                      year,
                                      style: GoogleFonts.roboto(fontSize: 13),
                                    ),
                                  );
                                }).toList(),
                                onChanged: (value) {
                                  setDialogState(() {
                                    selectedYear = value;
                                  });
                                },
                                validator: (value) {
                                  if (value == null) {
                                    return 'Required';
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isLoading
                  ? null
                  : () {
                      Navigator.pop(context);
                    },
              child: Text('Cancel', style: GoogleFonts.roboto()),
            ),
            ElevatedButton(
              onPressed: isLoading
                  ? null
                  : () async {
                      if (formKey.currentState!.validate() &&
                          selectedGenres.isNotEmpty) {
                        setDialogState(() {
                          isLoading = true;
                        });

                        try {
                          // Upload image to Cloudinary first if selected
                          if (selectedImage != null) {
                            print('Starting Cloudinary upload...');
                            uploadedImageUrl = await cloudinaryService
                                .uploadImage(selectedImage!);
                            print('Upload result: $uploadedImageUrl');

                            if (uploadedImageUrl == null ||
                                uploadedImageUrl!.isEmpty) {
                              throw Exception(
                                'Failed to upload image to Cloudinary. Please check your internet connection and try again.',
                              );
                            }
                          }

                          // Combine selected genres with custom genres
                          // Remove 'Other' from the list and add custom genres instead
                          List<String> finalGenres = selectedGenres
                              .where((g) => g != 'Other')
                              .toList();
                          finalGenres.addAll(customGenres);

                          // Combine publish date from dropdowns
                          final publishDate =
                              '$selectedMonth $selectedDay, $selectedYear';

                          // Save book data to Firebase with Cloudinary image URL
                          await _firestore.collection('books').add({
                            'userId': _authService.currentUser?.uid,
                            'title': titleController.text.trim(),
                            'author': authorController.text.trim(),
                            'genres': finalGenres,
                            'blurb': blurbController.text.trim(),
                            'publishDate': publishDate,
                            'imageUrl': uploadedImageUrl ?? '',
                            'createdAt': FieldValue.serverTimestamp(),
                          });
                          if (context.mounted) {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Book added successfully!'),
                                backgroundColor: Colors.green,
                              ),
                            );
                          }
                        } catch (e) {
                          setDialogState(() {
                            isLoading = false;
                          });
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Error: ${e.toString()}'),
                                backgroundColor: const Color(0xFF2D2D2D),
                              ),
                            );
                          }
                        }
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
              ),
              child: isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Text('Add Book', style: GoogleFonts.roboto()),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteBook(String bookId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Delete Book',
          style: GoogleFonts.roboto(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Are you sure you want to delete this book?',
          style: GoogleFonts.roboto(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: GoogleFonts.roboto()),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2D2D2D),
              foregroundColor: Colors.white,
            ),
            child: Text('Delete', style: GoogleFonts.roboto()),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _firestore.collection('books').doc(bookId).delete();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Book deleted successfully!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${e.toString()}'),
              backgroundColor: const Color(0xFF2D2D2D),
            ),
          );
        }
      }
    }
  }
}
