import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/GmailAuthService.dart';
import 'owner_profile_page.dart';
import 'login_page_usingGmail.dart';

class BookDetailPage extends StatefulWidget {
  final String bookId;

  const BookDetailPage({super.key, required this.bookId});

  @override
  State<BookDetailPage> createState() => _BookDetailPageState();
}

class _BookDetailPageState extends State<BookDetailPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GmailAuthService _authService = GmailAuthService();
  final TextEditingController _reportReasonController = TextEditingController();
  bool _isDescriptionExpanded = false;
  String? _selectedReportReason;
  bool _isUploadingReport = false;

  final List<String> _reportReasons = [
    'Misleading information',
    'Inappropriate content',
    'Damaged book',
    'Wrong book details',
    'Other',
  ];

  @override
  void dispose() {
    _reportReasonController.dispose();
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
                  Icons.book_outlined,
                  color: Colors.white,
                  size: 32,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Sign In to Borrow',
                style: GoogleFonts.roboto(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF2D2D2D),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Please sign in to borrow this book and connect with the owner.',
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
                        builder: (context) =>
                            LoginPageUsingGmail(redirectBookId: widget.bookId),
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
    return StreamBuilder<DocumentSnapshot>(
      stream: _firestore.collection('books').doc(widget.bookId).snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.hasData && snapshot.data!.exists
            ? snapshot.data!.data() as Map<String, dynamic>
            : null;

        return Scaffold(
          backgroundColor: const Color(0xFFF5F5F7),
          extendBody: true,
          floatingActionButton: data != null
              ? Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  width: double.infinity,
                  height: 56,
                  child: FloatingActionButton.extended(
                    onPressed: () {
                      // Check if user is logged in before showing borrow dialog
                      if (_authService.currentUser == null) {
                        _showSignInModal();
                      } else {
                        _showBorrowRequestDialog(context, data);
                      }
                    },
                    backgroundColor: const Color(0xFF2D2D2D),
                    foregroundColor: Colors.white,
                    elevation: 8,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    label: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.book_outlined, size: 22),
                        const SizedBox(width: 10),
                        Text(
                          'Borrow This Book',
                          style: GoogleFonts.roboto(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : null,
          floatingActionButtonLocation:
              FloatingActionButtonLocation.centerFloat,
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
              'Book Details',
              style: GoogleFonts.roboto(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            centerTitle: true,
            actions: [
              if (data != null)
                IconButton(
                  icon: const Icon(
                    Icons.flag_outlined,
                    color: Colors.white,
                    size: 22,
                  ),
                  onPressed: () => _showReportBookModal(data),
                ),
            ],
          ),
          body: Builder(
            builder: (context) {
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

              if (!snapshot.hasData || !snapshot.data!.exists) {
                return const Center(child: Text('Book not found'));
              }

              final bookData = snapshot.data!.data() as Map<String, dynamic>;
              final title = bookData['title'] ?? '';
              final author = bookData['author'] ?? '';
              final blurb = bookData['blurb'] ?? '';
              final genres = _getGenresList(bookData);
              final publishDate = bookData['publishDate'] ?? '';
              final imageUrl = bookData['imageUrl'] ?? '';
              final ownerId = bookData['userId'] ?? '';

              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  children: [
                    // Book Header
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 5),
                          ),
                        ],
                        borderRadius: const BorderRadius.only(
                          bottomLeft: Radius.circular(30),
                          bottomRight: Radius.circular(30),
                        ),
                      ),
                      child: Column(
                        children: [
                          const SizedBox(height: 24),
                          // Book Cover
                          Container(
                            width: 160,
                            height: 240,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.2),
                                  blurRadius: 15,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: imageUrl.isNotEmpty
                                  ? Image.network(
                                      imageUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) =>
                                              _buildPlaceholderCover(),
                                    )
                                  : _buildPlaceholderCover(),
                            ),
                          ),
                          const SizedBox(height: 20),
                          // Title
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Text(
                              title,
                              style: GoogleFonts.roboto(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: const Color(0xFF2D2D2D),
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(height: 8),
                          // Author
                          Text(
                            'by $author',
                            style: GoogleFonts.roboto(
                              fontSize: 14,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 16),
                          // Genre Chips
                          if (genres.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                              ),
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                alignment: WrapAlignment.center,
                                children: genres.map((genre) {
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF5F5F7),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: Colors.grey.shade300,
                                      ),
                                    ),
                                    child: Text(
                                      genre,
                                      style: GoogleFonts.roboto(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.grey.shade700,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Owner Card
                    if (ownerId.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: _buildOwnerCard(ownerId),
                      ),
                    const SizedBox(height: 24),
                    // About This Book Section
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 4,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF2D2D2D),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'About This Book',
                                  style: GoogleFonts.roboto(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF2D2D2D),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            if (publishDate.isNotEmpty) ...[
                              Row(
                                children: [
                                  Icon(
                                    Icons.calendar_today,
                                    size: 16,
                                    color: Colors.grey.shade600,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Published: $publishDate',
                                    style: GoogleFonts.roboto(
                                      fontSize: 13,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                            ],
                            if (blurb.isNotEmpty) ...[
                              Text(
                                _isDescriptionExpanded || blurb.length <= 150
                                    ? blurb
                                    : '${blurb.substring(0, 150)}...',
                                style: GoogleFonts.roboto(
                                  fontSize: 14,
                                  color: Colors.grey.shade700,
                                  height: 1.5,
                                ),
                              ),
                              if (blurb.length > 150)
                                GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      _isDescriptionExpanded =
                                          !_isDescriptionExpanded;
                                    });
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      _isDescriptionExpanded
                                          ? 'Show less'
                                          : 'Read more',
                                      style: GoogleFonts.roboto(
                                        fontSize: 14,
                                        color: Colors.blue,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Reviews Section
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 4,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF2D2D2D),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'Reviews from Borrowers',
                                style: GoogleFonts.roboto(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF2D2D2D),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _buildReviewsSection(ownerId),
                        ],
                      ),
                    ),
                    const SizedBox(height: 100),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  void _showBorrowRequestDialog(
    BuildContext context,
    Map<String, dynamic> bookData,
  ) async {
    // First, fetch approved borrow requests to get blocked date ranges
    final approvedRequests = await _firestore
        .collection('borrow_requests')
        .where('bookId', isEqualTo: widget.bookId)
        .where('status', isEqualTo: 'approved')
        .get();

    // Build list of blocked date ranges
    final List<Map<String, DateTime>> blockedRanges = [];
    for (var doc in approvedRequests.docs) {
      final data = doc.data();
      final borrowDate = (data['borrowDate'] as Timestamp?)?.toDate();
      final returnDate = (data['returnDate'] as Timestamp?)?.toDate();
      if (borrowDate != null && returnDate != null) {
        blockedRanges.add({'start': borrowDate, 'end': returnDate});
      }
    }

    // Helper function to check if a date is blocked
    bool isDateBlocked(DateTime date) {
      final dateOnly = DateTime(date.year, date.month, date.day);
      for (var range in blockedRanges) {
        final startOnly = DateTime(
          range['start']!.year,
          range['start']!.month,
          range['start']!.day,
        );
        final endOnly = DateTime(
          range['end']!.year,
          range['end']!.month,
          range['end']!.day,
        );
        if (!dateOnly.isBefore(startOnly) && !dateOnly.isAfter(endOnly)) {
          return true;
        }
      }
      return false;
    }

    // Helper function to check if a date range overlaps with blocked ranges
    bool doesRangeOverlap(DateTime start, DateTime end) {
      for (var range in blockedRanges) {
        final blockedStart = DateTime(
          range['start']!.year,
          range['start']!.month,
          range['start']!.day,
        );
        final blockedEnd = DateTime(
          range['end']!.year,
          range['end']!.month,
          range['end']!.day,
        );
        final startOnly = DateTime(start.year, start.month, start.day);
        final endOnly = DateTime(end.year, end.month, end.day);
        // Check if ranges overlap
        if (startOnly.isBefore(blockedEnd.add(const Duration(days: 1))) &&
            endOnly.isAfter(blockedStart.subtract(const Duration(days: 1)))) {
          return true;
        }
      }
      return false;
    }

    if (!context.mounted) return;

    final borrowDateController = TextEditingController();
    final borrowTimeController = TextEditingController();
    final returnDateController = TextEditingController();
    final returnTimeController = TextEditingController();
    final noteController = TextEditingController();
    DateTime? borrowDate;
    TimeOfDay? borrowTime;
    DateTime? returnDate;
    TimeOfDay? returnTime;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 400),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: const BoxDecoration(
                      color: Color(0xFF2D2D2D),
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(24),
                        topRight: Radius.circular(24),
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.book_outlined,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Borrow Request',
                          style: GoogleFonts.roboto(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Fill in the details below',
                          style: GoogleFonts.roboto(
                            fontSize: 13,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Content
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Show blocked dates info if any
                        if (blockedRanges.isNotEmpty) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.orange.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.orange.shade200),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.info_outline,
                                  color: Colors.orange.shade700,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Some dates are unavailable',
                                    style: GoogleFonts.roboto(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.orange.shade800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                        // Borrow Date Field
                        _buildFieldLabel(
                          'When to borrow',
                          Icons.calendar_today,
                        ),
                        const SizedBox(height: 8),
                        _buildDateTimeField(
                          controller: borrowDateController,
                          hint: 'Select date',
                          icon: Icons.calendar_today,
                          onTap: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: DateTime.now(),
                              firstDate: DateTime.now(),
                              lastDate: DateTime.now().add(
                                const Duration(days: 365),
                              ),
                              selectableDayPredicate: (DateTime day) {
                                return !isDateBlocked(day);
                              },
                            );
                            if (date != null) {
                              setDialogState(() {
                                borrowDate = date;
                                returnDate = null;
                                returnDateController.clear();
                                borrowTime = null;
                                borrowTimeController.clear();
                                borrowDateController.text =
                                    '${date.day}/${date.month}/${date.year}';
                              });
                            }
                          },
                        ),
                        Text(
                          'You can borrow for up to 7 days',
                          style: GoogleFonts.roboto(
                            fontSize: 11,
                            color: Colors.grey.shade500,
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Pickup Time Field
                        _buildFieldLabel('Pickup Time', Icons.access_time),
                        const SizedBox(height: 8),
                        _buildDateTimeField(
                          controller: borrowTimeController,
                          hint: '8:00 AM - 9:30 PM',
                          icon: Icons.access_time,
                          onTap: () async {
                            if (borrowDate == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Please select borrow date first',
                                    style: GoogleFonts.roboto(),
                                  ),
                                  backgroundColor: Colors.orange,
                                  behavior: SnackBarBehavior.floating,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              );
                              return;
                            }
                            final now = TimeOfDay.now();
                            TimeOfDay initialTime;
                            if (now.hour < 8) {
                              initialTime = const TimeOfDay(hour: 8, minute: 0);
                            } else if (now.hour > 21 ||
                                (now.hour == 21 && now.minute > 30)) {
                              initialTime = const TimeOfDay(
                                hour: 21,
                                minute: 30,
                              );
                            } else {
                              initialTime = now;
                            }

                            final time = await showTimePicker(
                              context: context,
                              initialTime: initialTime,
                            );
                            if (time != null) {
                              final totalMinutes = time.hour * 60 + time.minute;
                              const minMinutes = 8 * 60;
                              const maxMinutes = 21 * 60 + 30;

                              if (totalMinutes < minMinutes ||
                                  totalMinutes > maxMinutes) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Time must be between 8:00 AM - 9:30 PM',
                                      style: GoogleFonts.roboto(),
                                    ),
                                    backgroundColor: Colors.orange,
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                );
                                return;
                              }

                              setDialogState(() {
                                borrowTime = time;
                                borrowTimeController.text = time.format(
                                  context,
                                );
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 16),
                        // Return Date Field
                        _buildFieldLabel('When to return', Icons.event_repeat),
                        const SizedBox(height: 8),
                        _buildDateTimeField(
                          controller: returnDateController,
                          hint: 'Select return date',
                          icon: Icons.event_repeat,
                          onTap: () async {
                            if (borrowDate == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Please select borrow date first',
                                    style: GoogleFonts.roboto(),
                                  ),
                                  backgroundColor: Colors.orange,
                                  behavior: SnackBarBehavior.floating,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              );
                              return;
                            }

                            final maxReturnDate = borrowDate!.add(
                              const Duration(days: 7),
                            );
                            DateTime initialReturnDate = borrowDate!.add(
                              const Duration(days: 1),
                            );
                            while (isDateBlocked(initialReturnDate) &&
                                !initialReturnDate.isAfter(maxReturnDate)) {
                              initialReturnDate = initialReturnDate.add(
                                const Duration(days: 1),
                              );
                            }

                            final date = await showDatePicker(
                              context: context,
                              initialDate:
                                  initialReturnDate.isAfter(maxReturnDate)
                                  ? borrowDate!.add(const Duration(days: 1))
                                  : initialReturnDate,
                              firstDate: borrowDate!.add(
                                const Duration(days: 1),
                              ),
                              lastDate: maxReturnDate,
                              selectableDayPredicate: (DateTime day) {
                                return !doesRangeOverlap(borrowDate!, day);
                              },
                            );
                            if (date != null) {
                              setDialogState(() {
                                returnDate = date;
                                returnTime = null;
                                returnTimeController.clear();
                                returnDateController.text =
                                    '${date.day}/${date.month}/${date.year}';
                              });
                            }
                          },
                        ),
                        if (borrowDate != null)
                          Text(
                            'Latest: ${borrowDate!.add(const Duration(days: 7)).day}/${borrowDate!.add(const Duration(days: 7)).month}/${borrowDate!.add(const Duration(days: 7)).year}',
                            style: GoogleFonts.roboto(
                              fontSize: 11,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        const SizedBox(height: 16),
                        // Return Time Field
                        _buildFieldLabel('Return Time', Icons.access_time),
                        const SizedBox(height: 8),
                        _buildDateTimeField(
                          controller: returnTimeController,
                          hint: '8:00 AM - 9:30 PM',
                          icon: Icons.access_time,
                          onTap: () async {
                            if (returnDate == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Please select return date first',
                                    style: GoogleFonts.roboto(),
                                  ),
                                  backgroundColor: Colors.orange,
                                  behavior: SnackBarBehavior.floating,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              );
                              return;
                            }
                            final now = TimeOfDay.now();
                            TimeOfDay initialTime;
                            if (now.hour < 8) {
                              initialTime = const TimeOfDay(hour: 8, minute: 0);
                            } else if (now.hour > 21 ||
                                (now.hour == 21 && now.minute > 30)) {
                              initialTime = const TimeOfDay(
                                hour: 21,
                                minute: 30,
                              );
                            } else {
                              initialTime = now;
                            }

                            final time = await showTimePicker(
                              context: context,
                              initialTime: initialTime,
                            );
                            if (time != null) {
                              final totalMinutes = time.hour * 60 + time.minute;
                              const minMinutes = 8 * 60;
                              const maxMinutes = 21 * 60 + 30;

                              if (totalMinutes < minMinutes ||
                                  totalMinutes > maxMinutes) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Time must be between 8:00 AM - 9:30 PM',
                                      style: GoogleFonts.roboto(),
                                    ),
                                    backgroundColor: Colors.orange,
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                );
                                return;
                              }

                              setDialogState(() {
                                returnTime = time;
                                returnTimeController.text = time.format(
                                  context,
                                );
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 20),
                        // Note Field
                        _buildFieldLabel(
                          'Reason for borrowing',
                          Icons.edit_note,
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: noteController,
                          maxLines: 3,
                          style: GoogleFonts.roboto(fontSize: 14),
                          decoration: InputDecoration(
                            hintText:
                                'Tell the owner why you want to borrow...',
                            hintStyle: GoogleFonts.roboto(
                              color: Colors.grey.shade400,
                              fontSize: 13,
                            ),
                            filled: true,
                            fillColor: const Color(0xFFF5F5F7),
                            contentPadding: const EdgeInsets.all(16),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: Color(0xFF2D2D2D),
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Actions
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () => Navigator.pop(context),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(color: Colors.grey.shade300),
                              ),
                            ),
                            child: Text(
                              'Cancel',
                              style: GoogleFonts.roboto(
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () async {
                              if (borrowDate == null ||
                                  borrowTime == null ||
                                  returnDate == null ||
                                  returnTime == null ||
                                  noteController.text.trim().isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Please fill in all fields',
                                      style: GoogleFonts.roboto(),
                                    ),
                                    backgroundColor: const Color(0xFF2D2D2D),
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                );
                                return;
                              }

                              final borrowDateTime = DateTime(
                                borrowDate!.year,
                                borrowDate!.month,
                                borrowDate!.day,
                                borrowTime!.hour,
                                borrowTime!.minute,
                              );
                              final returnDateTime = DateTime(
                                returnDate!.year,
                                returnDate!.month,
                                returnDate!.day,
                                returnTime!.hour,
                                returnTime!.minute,
                              );

                              try {
                                final currentUser = _authService.currentUser;
                                if (currentUser == null) return;

                                final userDoc = await _firestore
                                    .collection('users')
                                    .doc(currentUser.uid)
                                    .get();
                                final userData = userDoc.data() ?? {};

                                await _firestore.collection('borrow_requests').add({
                                  'bookId': widget.bookId,
                                  'bookTitle': bookData['title'] ?? '',
                                  'bookImageUrl': bookData['imageUrl'] ?? '',
                                  'bookOwnerId': bookData['userId'] ?? '',
                                  'borrowerId': currentUser.uid,
                                  'borrowerName':
                                      '${userData['firstName'] ?? ''} ${userData['lastName'] ?? ''}'
                                          .trim(),
                                  'borrowerEmail': currentUser.email ?? '',
                                  'borrowDate': Timestamp.fromDate(
                                    borrowDateTime,
                                  ),
                                  'returnDate': Timestamp.fromDate(
                                    returnDateTime,
                                  ),
                                  'note': noteController.text.trim(),
                                  'status': 'pending',
                                  'createdAt': FieldValue.serverTimestamp(),
                                });

                                if (context.mounted) {
                                  Navigator.pop(context);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Request sent successfully!',
                                        style: GoogleFonts.roboto(),
                                      ),
                                      backgroundColor: Colors.green,
                                      behavior: SnackBarBehavior.floating,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  );
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Error: ${e.toString()}',
                                        style: GoogleFonts.roboto(),
                                      ),
                                      backgroundColor: const Color(0xFF2D2D2D),
                                      behavior: SnackBarBehavior.floating,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  );
                                }
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2D2D2D),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 0,
                            ),
                            child: Text(
                              'Confirm',
                              style: GoogleFonts.roboto(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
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
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String label, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey.shade600),
        const SizedBox(width: 8),
        Text(
          label,
          style: GoogleFonts.roboto(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF2D2D2D),
          ),
        ),
      ],
    );
  }

  Widget _buildDateTimeField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F5F7),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: Colors.grey.shade500),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                controller.text.isEmpty ? hint : controller.text,
                style: GoogleFonts.roboto(
                  fontSize: 14,
                  color: controller.text.isEmpty
                      ? Colors.grey.shade400
                      : const Color(0xFF2D2D2D),
                ),
              ),
            ),
            Icon(Icons.chevron_right, size: 20, color: Colors.grey.shade400),
          ],
        ),
      ),
    );
  }

  int _calculateAge(DateTime birthday) {
    final now = DateTime.now();
    int age = now.year - birthday.year;
    if (now.month < birthday.month ||
        (now.month == birthday.month && now.day < birthday.day)) {
      age--;
    }
    return age;
  }

  Widget _buildPlaceholderCover() {
    return Container(
      color: Colors.grey.shade300,
      child: Center(
        child: Icon(Icons.menu_book, size: 60, color: Colors.grey.shade400),
      ),
    );
  }

  Widget _buildOwnerCard(String ownerId) {
    return StreamBuilder<DocumentSnapshot>(
      stream: _firestore.collection('users').doc(ownerId).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Center(child: CircularProgressIndicator()),
          );
        }

        final userData = snapshot.data?.data() as Map<String, dynamic>?;
        if (userData == null) {
          return const SizedBox.shrink();
        }

        final firstName = userData['firstName'] ?? '';
        final lastName = userData['lastName'] ?? '';
        final profileImageUrl = userData['profileImageUrl'];
        final birthdayTimestamp = userData['birthday'] as Timestamp?;
        final birthday = birthdayTimestamp?.toDate();
        final age = birthday != null ? _calculateAge(birthday) : null;

        return GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => OwnerProfilePage(ownerId: ownerId),
              ),
            );
          },
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                // Owner Profile Image
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFF5F5F7),
                    border: Border.all(color: Colors.grey.shade200, width: 2),
                    image: profileImageUrl != null
                        ? DecorationImage(
                            image: NetworkImage(profileImageUrl),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: profileImageUrl == null
                      ? Icon(
                          Icons.person,
                          size: 28,
                          color: Colors.grey.shade400,
                        )
                      : null,
                ),
                const SizedBox(width: 14),
                // Owner Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF2D2D2D),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Owner',
                              style: GoogleFonts.roboto(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$firstName $lastName',
                        style: GoogleFonts.roboto(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF2D2D2D),
                        ),
                      ),
                      if (age != null)
                        Text(
                          '$age years old',
                          style: GoogleFonts.roboto(
                            fontSize: 12,
                            color: Colors.grey.shade500,
                          ),
                        ),
                    ],
                  ),
                ),
                // Arrow icon
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F5F7),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.arrow_forward_ios,
                    size: 14,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildReviewsSection(String ownerId) {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('reviews')
          .where('bookOwnerId', isEqualTo: ownerId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          print('Reviews error: ${snapshot.error}');
          return Center(
            child: Text(
              'Error loading reviews',
              style: GoogleFonts.roboto(color: Colors.red),
            ),
          );
        }

        final reviews = snapshot.data?.docs ?? [];

        // Sort reviews by createdAt in memory
        reviews.sort((a, b) {
          final aTime =
              (a.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
          final bTime =
              (b.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
          if (aTime == null || bTime == null) return 0;
          return bTime.compareTo(aTime);
        });

        if (reviews.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: Column(
                children: [
                  Icon(
                    Icons.rate_review_outlined,
                    size: 48,
                    color: Colors.grey.shade300,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No reviews yet',
                    style: GoogleFonts.roboto(
                      fontSize: 16,
                      color: Colors.grey.shade500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Be the first to review after borrowing!',
                    style: GoogleFonts.roboto(
                      fontSize: 12,
                      color: Colors.grey.shade400,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: reviews.length,
          itemBuilder: (context, index) {
            final reviewData = reviews[index].data() as Map<String, dynamic>;
            final reviewerId =
                reviewData['reviewerId'] ?? reviewData['borrowerId'];
            final reviewerName =
                reviewData['reviewerName'] ??
                reviewData['borrowerName'] ??
                'Anonymous';
            final reviewerProfileImage = reviewData['reviewerProfileImage'];
            final rating = (reviewData['rating'] ?? 0).toDouble();
            final comment = reviewData['comment'] ?? '';
            final createdAt = reviewData['createdAt'] as Timestamp?;
            final date = createdAt?.toDate();
            final ownerReply = reviewData['ownerReply'];
            final ownerReplyName = reviewData['ownerReplyName'] ?? 'Owner';
            final ownerReplyAt = reviewData['ownerReplyAt'] as Timestamp?;

            return Container(
              margin: EdgeInsets.only(
                bottom: index < reviews.length - 1 ? 16 : 0,
              ),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Reviewer Info - Clickable
                  GestureDetector(
                    onTap: () {
                      if (reviewerId != null) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                OwnerProfilePage(ownerId: reviewerId),
                          ),
                        );
                      }
                    },
                    child: Row(
                      children: [
                        // Reviewer Profile Image
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFFF5F5F7),
                            border: Border.all(
                              color: Colors.grey.shade200,
                              width: 1.5,
                            ),
                          ),
                          child: ClipOval(
                            child:
                                reviewerProfileImage != null &&
                                    reviewerProfileImage.isNotEmpty
                                ? Image.network(
                                    reviewerProfileImage,
                                    width: 44,
                                    height: 44,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      return Icon(
                                        Icons.person,
                                        size: 24,
                                        color: Colors.grey.shade400,
                                      );
                                    },
                                  )
                                : Icon(
                                    Icons.person,
                                    size: 24,
                                    color: Colors.grey.shade400,
                                  ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    reviewerName,
                                    style: GoogleFonts.roboto(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF2D2D2D),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.arrow_forward_ios,
                                    size: 12,
                                    color: Colors.grey.shade400,
                                  ),
                                ],
                              ),
                              if (date != null)
                                Text(
                                  _formatReviewDate(date),
                                  style: GoogleFonts.roboto(
                                    fontSize: 12,
                                    color: Colors.grey.shade500,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        // Star Rating
                        Row(
                          children: List.generate(5, (starIndex) {
                            return Icon(
                              starIndex < rating
                                  ? Icons.star
                                  : Icons.star_border,
                              color: Colors.amber,
                              size: 18,
                            );
                          }),
                        ),
                      ],
                    ),
                  ),
                  if (comment.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      comment,
                      style: GoogleFonts.roboto(
                        fontSize: 14,
                        color: Colors.grey.shade700,
                        height: 1.4,
                      ),
                    ),
                  ],
                  // Owner Reply Section
                  if (ownerReply != null && ownerReply.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F5F7),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.reply,
                                size: 16,
                                color: Colors.grey.shade600,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '$ownerReplyName (Owner)',
                                style: GoogleFonts.roboto(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF2D2D2D),
                                ),
                              ),
                              const Spacer(),
                              if (ownerReplyAt != null)
                                Text(
                                  _formatReviewDate(ownerReplyAt.toDate()),
                                  style: GoogleFonts.roboto(
                                    fontSize: 11,
                                    color: Colors.grey.shade500,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            ownerReply,
                            style: GoogleFonts.roboto(
                              fontSize: 13,
                              color: Colors.grey.shade700,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _formatReviewDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inDays == 0) {
      if (diff.inHours == 0) {
        return '${diff.inMinutes} minutes ago';
      }
      return '${diff.inHours} hours ago';
    } else if (diff.inDays == 1) {
      return 'Yesterday';
    } else if (diff.inDays < 7) {
      return '${diff.inDays} days ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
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

  void _showReportBookModal(Map<String, dynamic> bookData) {
    _selectedReportReason = null;
    _reportReasonController.clear();
    _isUploadingReport = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Report Book',
                      style: GoogleFonts.roboto(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF2D2D2D),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Reporting: ${bookData['title'] ?? 'Unknown Book'}',
                  style: GoogleFonts.roboto(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 16),

                // Reason chips
                Text(
                  'Select a reason:',
                  style: GoogleFonts.roboto(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF2D2D2D),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _reportReasons.map((reason) {
                    final isSelected = _selectedReportReason == reason;
                    return GestureDetector(
                      onTap: () {
                        setModalState(() {
                          _selectedReportReason = reason;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFF2D2D2D)
                              : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected
                                ? const Color(0xFF2D2D2D)
                                : Colors.grey.shade300,
                          ),
                        ),
                        child: Text(
                          reason,
                          style: GoogleFonts.roboto(
                            fontSize: 14,
                            color: isSelected ? Colors.white : Colors.black87,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),

                // Additional details text field
                Text(
                  'Additional details (required):',
                  style: GoogleFonts.roboto(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF2D2D2D),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _reportReasonController,
                  maxLines: 4,
                  decoration: InputDecoration(
                    hintText: 'Please describe the issue in detail...',
                    hintStyle: GoogleFonts.roboto(color: Colors.grey.shade400),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF2D2D2D)),
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                  ),
                ),
                const SizedBox(height: 20),

                // Submit button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _selectedReportReason == null || _reportReasonController.text.trim().isEmpty || _isUploadingReport
                        ? null
                        : () => _submitBookReport(bookData),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2D2D2D),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey.shade300,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isUploadingReport
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : Text(
                            'Submit Report',
                            style: GoogleFonts.roboto(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submitBookReport(Map<String, dynamic> bookData) async {
    final currentUser = _authService.currentUser;
    final details = _reportReasonController.text.trim();
    if (currentUser == null || _selectedReportReason == null || details.isEmpty) return;

    setState(() {
      _isUploadingReport = true;
    });

    try {
      await _firestore.collection('reported_books').add({
        'bookId': widget.bookId,
        'bookTitle': bookData['title'] ?? 'Unknown Book',
        'bookOwnerId': bookData['userId'],
        'reporterUserId': currentUser.uid,
        'reporterName': currentUser.displayName ?? 'Anonymous',
        'reason': _selectedReportReason,
        'additionalDetails': details,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        setState(() {
          _isUploadingReport = false;
        });
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Report submitted successfully',
              style: GoogleFonts.roboto(),
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isUploadingReport = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to submit report: $e',
              style: GoogleFonts.roboto(),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
