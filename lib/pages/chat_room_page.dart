import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/GmailAuthService.dart';

class ChatRoomPage extends StatefulWidget {
  final String chatroomId;
  final String otherUserName;
  final String bookTitle;
  final String? requestStatus; // Optional: pass the current request status

  const ChatRoomPage({
    super.key,
    required this.chatroomId,
    required this.otherUserName,
    required this.bookTitle,
    this.requestStatus,
  });

  @override
  State<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends State<ChatRoomPage> {
  final GmailAuthService _authService = GmailAuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isChatDisabled = false;
  String _disabledReason = '';
  Stream<QuerySnapshot>? _requestStatusStream;
  bool _showReviewPrompt = false;
  bool _isBorrower = false;
  String? _currentRequestId;
  Map<String, dynamic>? _currentRequestData;

  @override
  void initState() {
    super.initState();
    _setupChatStatusListener();
  }

  void _setupChatStatusListener() {
    final currentUserId = _authService.currentUser?.uid;

    // Parse chatroomId to get bookId (format: ownerId_borrowerId_bookId)
    final parts = widget.chatroomId.split('_');
    if (parts.length >= 3) {
      final bookId = parts.sublist(2).join('_');
      final ownerId = parts[0];
      final borrowerId = parts[1];

      // Check if current user is the borrower
      _isBorrower = currentUserId == borrowerId;

      // Set up real-time listener for borrow request status
      _requestStatusStream = _firestore
          .collection('borrow_requests')
          .where('bookId', isEqualTo: bookId)
          .where('bookOwnerId', isEqualTo: ownerId)
          .where('borrowerId', isEqualTo: borrowerId)
          .orderBy('createdAt', descending: true)
          .limit(1)
          .snapshots();

      _requestStatusStream?.listen((snapshot) async {
        if (snapshot.docs.isNotEmpty && mounted) {
          final doc = snapshot.docs.first;
          final data = doc.data() as Map<String, dynamic>?;
          final status = data?['status'];
          _currentRequestId = doc.id;
          _currentRequestData = data;

          if (status == 'returned') {
            // Check if borrower has already reviewed or skipped
            final hasReviewed = data?['hasReviewed'] ?? false;
            final skippedReview = data?['skippedReview'] ?? false;

            if (_isBorrower && !hasReviewed && !skippedReview) {
              // Show review prompt for borrower
              setState(() {
                _showReviewPrompt = true;
                _isChatDisabled = false;
              });
            } else {
              // Chat is disabled after review or skip
              setState(() {
                _showReviewPrompt = false;
                _isChatDisabled = true;
                _disabledReason =
                    'This chat has ended. The book has been returned.';
              });
            }
          } else if (status == 'cancelled') {
            setState(() {
              _showReviewPrompt = false;
              _isChatDisabled = true;
              _disabledReason =
                  'This chat has ended. The request was cancelled.';
            });
          }
        }
      });
    }

    // Check if the request status was passed initially
    if (widget.requestStatus == 'cancelled') {
      setState(() {
        _isChatDisabled = true;
        _disabledReason = 'This chat has ended. The request was cancelled.';
      });
    }
  }

  Future<void> _submitReview(int rating, String comment) async {
    if (_currentRequestId == null || _currentRequestData == null) return;

    try {
      // Get current user's profile info
      final userDoc = await _firestore
          .collection('users')
          .doc(_authService.currentUser!.uid)
          .get();
      final userData = userDoc.data() ?? {};
      final reviewerName =
          userData['name'] ??
          _currentRequestData!['borrowerName'] ??
          'Anonymous';
      final reviewerProfileImage = userData['profileImageUrl'];

      // Add review to reviews collection
      await _firestore.collection('reviews').add({
        'requestId': _currentRequestId,
        'bookId': _currentRequestData!['bookId'],
        'bookOwnerId': _currentRequestData!['bookOwnerId'],
        'borrowerId': _currentRequestData!['borrowerId'],
        'reviewerId': _authService.currentUser!.uid,
        'reviewerName': reviewerName,
        'reviewerProfileImage': reviewerProfileImage,
        'bookTitle': _currentRequestData!['bookTitle'],
        'rating': rating,
        'comment': comment,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Mark request as reviewed
      await _firestore
          .collection('borrow_requests')
          .doc(_currentRequestId)
          .update({'hasReviewed': true});

      if (mounted) {
        setState(() {
          _showReviewPrompt = false;
          _isChatDisabled = true;
          _disabledReason = 'This chat has ended. Thank you for your review!';
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Thank you for your review!',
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
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error submitting review: $e'),
            backgroundColor: const Color(0xFF2D2D2D),
          ),
        );
      }
    }
  }

  Future<void> _skipReview() async {
    if (_currentRequestId == null) return;

    try {
      await _firestore
          .collection('borrow_requests')
          .doc(_currentRequestId)
          .update({'skippedReview': true});

      if (mounted) {
        setState(() {
          _showReviewPrompt = false;
          _isChatDisabled = true;
          _disabledReason = 'This chat has ended. The book has been returned.';
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: const Color(0xFF2D2D2D),
          ),
        );
      }
    }
  }

  void _showReviewDialog() {
    int selectedRating = 0;
    final commentController = TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.rate_review,
                    size: 32,
                    color: Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Leave a Review',
                  style: GoogleFonts.roboto(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'How was your experience with the book owner?',
                  style: GoogleFonts.roboto(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                // Star Rating
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    return GestureDetector(
                      onTap: () {
                        setDialogState(() {
                          selectedRating = index + 1;
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Icon(
                          index < selectedRating
                              ? Icons.star
                              : Icons.star_border,
                          color: index < selectedRating
                              ? Colors.amber
                              : Colors.grey.shade400,
                          size: 36,
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 20),
                // Comment Field
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F5F7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    controller: commentController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: 'Write your review (optional)',
                      hintStyle: GoogleFonts.roboto(
                        color: Colors.grey.shade500,
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.all(16),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                // Buttons
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                          _skipReview();
                        },
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(color: Colors.grey.shade300),
                          ),
                        ),
                        child: Text(
                          'Skip',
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
                        onPressed: selectedRating > 0
                            ? () {
                                Navigator.pop(context);
                                _submitReview(
                                  selectedRating,
                                  commentController.text.trim(),
                                );
                              }
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2D2D2D),
                          disabledBackgroundColor: Colors.grey.shade300,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Submit',
                          style: GoogleFonts.roboto(
                            color: selectedRating > 0
                                ? Colors.white
                                : Colors.grey.shade500,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    final currentUser = _authService.currentUser;
    if (currentUser == null) return;

    final message = _messageController.text.trim();
    _messageController.clear();

    try {
      await _firestore
          .collection('chatrooms')
          .doc(widget.chatroomId)
          .collection('messages')
          .add({
            'senderId': currentUser.uid,
            'senderEmail': currentUser.email,
            'message': message,
            'timestamp': FieldValue.serverTimestamp(),
          });

      await _firestore.collection('chatrooms').doc(widget.chatroomId).update({
        'lastMessage': message,
        'lastMessageTime': FieldValue.serverTimestamp(),
      });

      // No need to manually scroll anymore because 'reverse: true' handles it!
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: const Color(0xFF2D2D2D),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = _authService.currentUser?.uid;

    return Scaffold(
      backgroundColor: Colors.white,
      // 1. APPBAR IS BLACK AGAIN
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 45, 45, 45),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: Colors.grey.shade700,
              child: Text(
                widget.otherUserName.isNotEmpty
                    ? widget.otherUserName[0].toUpperCase()
                    : '?',
                style: GoogleFonts.roboto(
                  fontSize: 14,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.otherUserName,
                    style: GoogleFonts.roboto(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Ref: ${widget.bookTitle}',
                    style: GoogleFonts.roboto(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline, color: Colors.white),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestore
                  .collection('chatrooms')
                  .doc(widget.chatroomId)
                  .collection('messages')
                  // 2. ORDER BY DESCENDING (Newest first) so 'reverse' works correctly
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          radius: 40,
                          backgroundColor: Colors.grey.shade100,
                          child: Icon(
                            Icons.waving_hand,
                            size: 40,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Say hi to ${widget.otherUserName}!',
                          style: GoogleFonts.roboto(color: Colors.grey),
                        ),
                      ],
                    ),
                  );
                }

                final messages = snapshot.data!.docs;

                return ListView.builder(
                  controller: _scrollController,
                  // 3. REVERSE TRUE: This makes the chat start from the bottom
                  reverse: true,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 20,
                  ),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message =
                        messages[index].data() as Map<String, dynamic>;
                    final isMe = message['senderId'] == currentUserId;

                    // Logic to show avatar.
                    // Note: Since list is reversed, 'index + 1' is actually the OLDER message.
                    bool showAvatar = !isMe;
                    // Check if previous message (visually below) was from same sender
                    if (index > 0) {
                      final newerMessage =
                          messages[index - 1].data() as Map<String, dynamic>;
                      if (newerMessage['senderId'] == message['senderId']) {
                        // If the message below me (newer) is from same person, hide avatar here?
                        // Usually we want avatar on the LAST message of the block.
                        // In reverse list, index 0 is bottom.
                      }
                    }

                    // Check if it's a system message (invoice/cancellation)
                    final isSystemMessage = message['senderId'] == 'system';
                    final messageText =
                        message['message'] ?? message['text'] ?? '';

                    // System messages (invoices, cancellations)
                    if (isSystemMessage) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Text(
                            messageText,
                            style: GoogleFonts.roboto(
                              fontSize: 13,
                              color: Colors.black87,
                              height: 1.4,
                            ),
                          ),
                        ),
                      );
                    }

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        mainAxisAlignment: isMe
                            ? MainAxisAlignment.end
                            : MainAxisAlignment.start,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (!isMe) ...[
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: Colors.grey.shade300,
                              child: Text(
                                widget.otherUserName[0].toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.black,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],

                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: isMe
                                    ? const Color.fromARGB(
                                        255,
                                        45,
                                        45,
                                        45,
                                      ) // Black for Me
                                    : const Color(
                                        0xFFEFEFEF,
                                      ), // Light Grey for Them
                                borderRadius: BorderRadius.only(
                                  topLeft: const Radius.circular(22),
                                  topRight: const Radius.circular(22),
                                  bottomLeft: Radius.circular(isMe ? 22 : 4),
                                  bottomRight: Radius.circular(isMe ? 4 : 22),
                                ),
                              ),
                              child: Text(
                                messageText,
                                style: GoogleFonts.roboto(
                                  fontSize: 15,
                                  color: isMe ? Colors.white : Colors.black,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // Input Area - Show review prompt, disabled state, or normal input
          if (_showReviewPrompt)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Colors.grey.shade200)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F5F7),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.rate_review,
                            color: Colors.grey.shade600,
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Book Returned Successfully!',
                                  style: GoogleFonts.roboto(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Would you like to leave a review for the owner?',
                                  style: GoogleFonts.roboto(
                                    color: Colors.grey.shade600,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: _skipReview,
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(color: Colors.grey.shade300),
                              ),
                            ),
                            child: Text(
                              'No Thanks',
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
                            onPressed: _showReviewDialog,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2D2D2D),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              'Leave Review',
                              style: GoogleFonts.roboto(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            )
          else if (_isChatDisabled)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F5F7),
                border: Border(top: BorderSide(color: Colors.grey.shade300)),
              ),
              child: SafeArea(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.lock_outline,
                      color: Colors.grey.shade500,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        _disabledReason,
                        style: GoogleFonts.roboto(
                          color: Colors.grey.shade600,
                          fontSize: 13,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Colors.grey.shade200)),
              ),
              child: SafeArea(
                child: Row(
                  children: [
                    // Camera Icon (Black)
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: Color.fromARGB(
                          255,
                          45,
                          45,
                          45,
                        ), // Black background
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.camera_alt,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),

                    // Text Field
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFEFEF),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: TextField(
                          controller: _messageController,
                          style: const TextStyle(fontSize: 15),
                          decoration: InputDecoration(
                            hintText: 'Message...',
                            hintStyle: GoogleFonts.roboto(
                              color: Colors.grey.shade600,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 12,
                            ),
                          ),
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _sendMessage(),
                        ),
                      ),
                    ),

                    const SizedBox(width: 8),

                    // Send Button (Icon only, or Black Circle)
                    if (_messageController.text.isNotEmpty || true)
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(
                          color: Colors.transparent,
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          constraints: BoxConstraints(),
                          icon: const Icon(
                            Icons.send_rounded,
                            color: Color.fromARGB(255, 45, 45, 45),
                          ),
                          onPressed: _sendMessage,
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
