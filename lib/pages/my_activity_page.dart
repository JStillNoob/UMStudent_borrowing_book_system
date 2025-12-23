import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/GmailAuthService.dart';
import 'profile_page.dart';

class MyActivityPage extends StatefulWidget {
  const MyActivityPage({super.key});

  @override
  State<MyActivityPage> createState() => _MyActivityPageState();
}

class _MyActivityPageState extends State<MyActivityPage>
    with SingleTickerProviderStateMixin {
  final GmailAuthService _authService = GmailAuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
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
            const Icon(Icons.menu_book_outlined, color: Colors.white, size: 24),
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
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: [
            Tab(
              child: Text(
                'Incoming Requests',
                style: GoogleFonts.roboto(fontSize: 14),
              ),
            ),
            Tab(
              child: Text(
                'My Requests',
                style: GoogleFonts.roboto(fontSize: 14),
              ),
            ),
          ],
        ),
      ),
      body: currentUserId == null
          ? const Center(child: Text('Please log in'))
          : TabBarView(
              controller: _tabController,
              children: [
                _buildIncomingRequests(currentUserId),
                _buildMyRequests(currentUserId),
              ],
            ),
    );
  }

  // Incoming Requests - Books you own that others want to borrow
  Widget _buildIncomingRequests(String currentUserId) {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('borrow_requests')
          .where('bookOwnerId', isEqualTo: currentUserId)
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
                  Icons.inbox_outlined,
                  size: 64,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 16),
                Text(
                  'No incoming requests',
                  style: GoogleFonts.roboto(
                    fontSize: 18,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            final request = snapshot.data!.docs[index];
            final data = request.data() as Map<String, dynamic>;
            return _buildIncomingRequestCard(request.id, data);
          },
        );
      },
    );
  }

  Widget _buildIncomingRequestCard(
    String requestId,
    Map<String, dynamic> data,
  ) {
    final status = data['status'] ?? 'pending';
    final borrowDate = (data['borrowDate'] as Timestamp?)?.toDate();
    final returnDate = (data['returnDate'] as Timestamp?)?.toDate();
    final extensionRequested = data['extensionRequested'] ?? false;
    final extensionStatus = data['extensionStatus'];
    final newReturnDate = (data['newReturnDate'] as Timestamp?)?.toDate();
    final extensionNote = data['extensionNote'];

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Book Image
                Container(
                  width: 60,
                  height: 90,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: Colors.grey.shade300,
                  ),
                  child:
                      data['bookImageUrl'] != null &&
                          data['bookImageUrl'].isNotEmpty
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            data['bookImageUrl'],
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return const Icon(Icons.book, size: 30);
                            },
                          ),
                        )
                      : const Icon(Icons.book, size: 30),
                ),
                const SizedBox(width: 12),
                // Request Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data['bookTitle'] ?? 'Unknown Book',
                        style: GoogleFonts.roboto(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Requested by: ${data['borrowerName'] ?? 'Unknown'}',
                        style: GoogleFonts.roboto(
                          fontSize: 14,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        data['borrowerEmail'] ?? '',
                        style: GoogleFonts.roboto(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                // Status Badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _getStatusColor(status).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    status.toUpperCase(),
                    style: GoogleFonts.roboto(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: _getStatusColor(status),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Dates with time
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      size: 16,
                      color: Colors.grey.shade600,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'Pickup: ${_formatDateTime(borrowDate)}',
                        style: GoogleFonts.roboto(
                          fontSize: 12,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.event_repeat,
                      size: 16,
                      color: Colors.grey.shade600,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'Return: ${_formatDateTime(returnDate)}',
                        style: GoogleFonts.roboto(
                          fontSize: 12,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Note
            if (data['note'] != null && data['note'].toString().isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Reason:',
                      style: GoogleFonts.roboto(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      data['note'],
                      style: GoogleFonts.roboto(
                        fontSize: 13,
                        color: Colors.grey.shade800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            // Extension Request Section (for approved requests with pending extension)
            if (status == 'approved' &&
                extensionRequested &&
                extensionStatus == 'pending') ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.extension,
                          size: 18,
                          color: Colors.blue.shade700,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Extension Request',
                          style: GoogleFonts.roboto(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue.shade700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'New return date: ${newReturnDate != null ? '${newReturnDate.month}/${newReturnDate.day}/${newReturnDate.year}' : 'N/A'}',
                      style: GoogleFonts.roboto(
                        fontSize: 13,
                        color: Colors.blue.shade800,
                      ),
                    ),
                    if (extensionNote != null &&
                        extensionNote.toString().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Reason: $extensionNote',
                        style: GoogleFonts.roboto(
                          fontSize: 12,
                          color: Colors.blue.shade700,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _handleExtensionResponse(
                              requestId,
                              false,
                              data,
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.grey.shade600,
                              side: BorderSide(color: Colors.grey.shade300),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: Text('Decline', style: GoogleFonts.roboto()),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => _showExtensionApproveConfirmation(
                              requestId,
                              data,
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2D2D2D),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: Text('Approve', style: GoogleFonts.roboto()),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            // Action Buttons (only show for pending requests)
            if (status == 'pending')
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () =>
                          _handleRequestResponse(requestId, 'declined', data),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.grey.shade600,
                        side: BorderSide(color: Colors.grey.shade300),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text('Decline', style: GoogleFonts.roboto()),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () =>
                          _showApproveConfirmation(requestId, data),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2D2D2D),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text('Approve', style: GoogleFonts.roboto()),
                    ),
                  ),
                ],
              ),
            // Handover and Cancel Buttons (only show for approved requests)
            if (status == 'approved' &&
                !(extensionRequested && extensionStatus == 'pending'))
              _buildOwnerApprovedActions(requestId, data, borrowDate),
            // Handed over status - show waiting for return message
            if (status == 'handed_over')
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F5F7),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Row(
                  children: [
                    Icon(Icons.hourglass_bottom, color: Colors.grey.shade700),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Book has been handed over. Waiting for return.',
                        style: GoogleFonts.roboto(
                          fontSize: 13,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            // Returned status - show completed message
            if (status == 'returned')
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.green.shade700),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Book has been returned. Transaction completed!',
                        style: GoogleFonts.roboto(
                          fontSize: 13,
                          color: Colors.green.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            // Cancelled no-show status
            if (status == 'cancelled_no_show')
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.cancel, color: Colors.red.shade700),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Cancelled due to borrower no-show.',
                        style: GoogleFonts.roboto(
                          fontSize: 13,
                          color: Colors.red.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  // My Requests - Books you want to borrow
  Widget _buildMyRequests(String currentUserId) {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('borrow_requests')
          .where('borrowerId', isEqualTo: currentUserId)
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
                  Icons.book_outlined,
                  size: 64,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 16),
                Text(
                  'No borrow requests yet',
                  style: GoogleFonts.roboto(
                    fontSize: 18,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            final request = snapshot.data!.docs[index];
            final data = request.data() as Map<String, dynamic>;
            return _buildMyRequestCard(request.id, data);
          },
        );
      },
    );
  }

  Widget _buildMyRequestCard(String requestId, Map<String, dynamic> data) {
    final status = data['status'] ?? 'pending';
    final borrowDate = (data['borrowDate'] as Timestamp?)?.toDate();
    final returnDate = (data['returnDate'] as Timestamp?)?.toDate();
    final extensionRequested = data['extensionRequested'] ?? false;
    final extensionStatus = data['extensionStatus'];
    final newReturnDate = (data['newReturnDate'] as Timestamp?)?.toDate();

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Book Image
                Container(
                  width: 60,
                  height: 90,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: Colors.grey.shade300,
                  ),
                  child:
                      data['bookImageUrl'] != null &&
                          data['bookImageUrl'].isNotEmpty
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            data['bookImageUrl'],
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return const Icon(Icons.book, size: 30);
                            },
                          ),
                        )
                      : const Icon(Icons.book, size: 30),
                ),
                const SizedBox(width: 12),
                // Request Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data['bookTitle'] ?? 'Unknown Book',
                        style: GoogleFonts.roboto(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.calendar_today,
                                size: 14,
                                color: Colors.grey.shade600,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  'Pickup: ${_formatDateTime(borrowDate)}',
                                  style: GoogleFonts.roboto(
                                    fontSize: 11,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(
                                Icons.event_repeat,
                                size: 14,
                                color: Colors.grey.shade600,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  'Return: ${_formatDateTime(returnDate)}',
                                  style: GoogleFonts.roboto(
                                    fontSize: 11,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: _getStatusColor(status).withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              status.toUpperCase(),
                              style: GoogleFonts.roboto(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: _getStatusColor(status),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            // Extension status display
            if (extensionRequested) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: extensionStatus == 'approved'
                      ? Colors.green.shade50
                      : extensionStatus == 'declined'
                      ? Colors.red.shade50
                      : Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: extensionStatus == 'approved'
                        ? Colors.green.shade200
                        : extensionStatus == 'declined'
                        ? Colors.red.shade200
                        : Colors.blue.shade200,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      extensionStatus == 'approved'
                          ? Icons.check_circle
                          : extensionStatus == 'declined'
                          ? Icons.cancel
                          : Icons.access_time,
                      size: 18,
                      color: extensionStatus == 'approved'
                          ? Colors.green
                          : extensionStatus == 'declined'
                          ? Colors.red
                          : Colors.blue,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        extensionStatus == 'approved'
                            ? 'Extension approved! New return: ${newReturnDate != null ? '${newReturnDate.month}/${newReturnDate.day}/${newReturnDate.year}' : 'N/A'}'
                            : extensionStatus == 'declined'
                            ? 'Extension request declined'
                            : 'Extension pending (until ${newReturnDate != null ? '${newReturnDate.month}/${newReturnDate.day}/${newReturnDate.year}' : 'N/A'})',
                        style: GoogleFonts.roboto(
                          fontSize: 12,
                          color: extensionStatus == 'approved'
                              ? Colors.green.shade700
                              : extensionStatus == 'declined'
                              ? Colors.red.shade700
                              : Colors.blue.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            // Request Extension button (only for approved/handed_over requests without pending extension, 1 day before due)
            if ((status == 'approved' || status == 'handed_over') &&
                !extensionRequested &&
                returnDate != null &&
                _isDueDateNear(returnDate)) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _showExtensionRequestDialog(requestId, data),
                  icon: const Icon(Icons.add_circle_outline, size: 18),
                  label: Text('Request Extension', style: GoogleFonts.roboto()),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF2D2D2D),
                    side: const BorderSide(color: Color(0xFF2D2D2D)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ],
            // Early Return button (only for handed_over status)
            if (status == 'handed_over') ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () =>
                      _showEarlyReturnConfirmation(requestId, data),
                  icon: const Icon(Icons.assignment_return, size: 18),
                  label: Text('Return Book Now', style: GoogleFonts.roboto()),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2D2D2D),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ],
            // Returned status message
            if (status == 'returned') ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.green.shade700),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Book returned successfully! Thank you for using BookLink.',
                        style: GoogleFonts.roboto(
                          fontSize: 13,
                          color: Colors.green.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            // Cancelled no-show status message
            if (status == 'cancelled_no_show') ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.cancel, color: Colors.red.shade700),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Request was cancelled due to no-show.',
                        style: GoogleFonts.roboto(
                          fontSize: 13,
                          color: Colors.red.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return Colors.green;
      case 'declined':
        return Colors.red;
      case 'handed_over':
        return Colors.teal;
      case 'returned':
        return Colors.blue;
      case 'cancelled_no_show':
        return Colors.red.shade800;
      default:
        return Colors.orange;
    }
  }

  Future<void> _handleRequestResponse(
    String requestId,
    String newStatus,
    Map<String, dynamic> requestData,
  ) async {
    try {
      await _firestore.collection('borrow_requests').doc(requestId).update({
        'status': newStatus,
        'respondedAt': FieldValue.serverTimestamp(),
      });

      // If approved, create chatroom
      if (newStatus == 'approved') {
        await _createChatroom(requestData);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              newStatus == 'approved'
                  ? 'Request approved! Chatroom created.'
                  : 'Request declined',
            ),
            backgroundColor: newStatus == 'approved'
                ? Colors.green
                : Colors.red,
          ),
        );
      }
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

  Future<void> _createChatroom(Map<String, dynamic> requestData) async {
    final currentUserId = _authService.currentUser?.uid;
    if (currentUserId == null) return;

    final borrowerId = requestData['borrowerId'];
    final bookOwnerId = requestData['bookOwnerId'];

    // Create a unique chatroom ID
    final chatroomId = '${bookOwnerId}_${borrowerId}_${requestData['bookId']}';

    await _firestore.collection('chatrooms').doc(chatroomId).set({
      'participants': [bookOwnerId, borrowerId],
      'bookId': requestData['bookId'],
      'bookTitle': requestData['bookTitle'],
      'bookImageUrl': requestData['bookImageUrl'],
      'borrowerId': borrowerId,
      'borrowerName': requestData['borrowerName'],
      'ownerId': bookOwnerId,
      'createdAt': FieldValue.serverTimestamp(),
      'lastMessage': 'Chat started',
      'lastMessageTime': FieldValue.serverTimestamp(),
    });
  }

  // Build owner actions for approved requests (handover and cancel)
  Widget _buildOwnerApprovedActions(
    String requestId,
    Map<String, dynamic> data,
    DateTime? borrowDate,
  ) {
    final now = DateTime.now();
    final bool canCancel =
        borrowDate != null &&
        now.isAfter(borrowDate.add(const Duration(hours: 1)));

    return Column(
      children: [
        // Handover button - always show for approved status
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => _showHandoverConfirmation(requestId, data),
            icon: const Icon(Icons.handshake),
            label: Text('Book Handed Over', style: GoogleFonts.roboto()),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2D2D2D),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        // Cancel no-show button - only show after 1 hour of borrow time
        if (canCancel)
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _showCancelNoShowConfirmation(requestId, data),
              icon: const Icon(Icons.cancel_outlined),
              label: Text('Cancel (No Show)', style: GoogleFonts.roboto()),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.grey.shade600,
                side: BorderSide(color: Colors.grey.shade300),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          )
        else if (borrowDate != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Cancel option available ${_formatTimeUntilCancel(borrowDate)}',
              style: GoogleFonts.roboto(
                fontSize: 11,
                color: Colors.grey.shade600,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
      ],
    );
  }

  String _formatTimeUntilCancel(DateTime borrowDate) {
    final cancelTime = borrowDate.add(const Duration(hours: 1));
    final now = DateTime.now();
    final diff = cancelTime.difference(now);

    if (diff.isNegative) return 'now';
    if (diff.inHours > 0) {
      return 'in ${diff.inHours}h ${diff.inMinutes % 60}m';
    }
    return 'in ${diff.inMinutes}m';
  }

  void _showHandoverConfirmation(String requestId, Map<String, dynamic> data) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Color(0xFFF5F5F7),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.handshake,
                  size: 32,
                  color: Color(0xFF2D2D2D),
                ),
              ),
              const SizedBox(height: 20),
              // Title
              Text(
                'Confirm Handover',
                style: GoogleFonts.roboto(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF2D2D2D),
                ),
              ),
              const SizedBox(height: 12),
              // Subtitle
              Text(
                'Confirm that you have handed over the book to ${data['borrowerName']}?',
                style: GoogleFonts.roboto(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              // Info Box
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F5F7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 20,
                      color: Colors.grey.shade700,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'An invoice will be sent to your chat.',
                        style: GoogleFonts.roboto(
                          fontSize: 13,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // Buttons
              Row(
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
                        Navigator.pop(context);
                        await _handleHandover(requestId, data);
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
                        style: GoogleFonts.roboto(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleHandover(
    String requestId,
    Map<String, dynamic> data,
  ) async {
    try {
      final handoverTime = DateTime.now();

      // Update request status
      await _firestore.collection('borrow_requests').doc(requestId).update({
        'status': 'handed_over',
        'handedOverAt': FieldValue.serverTimestamp(),
      });

      // Send invoice to chat
      await _sendInvoiceToChat(data, 'handover', handoverTime);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Book handover confirmed! Invoice sent to chat.',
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
            content: Text('Error: ${e.toString()}'),
            backgroundColor: const Color(0xFF2D2D2D),
          ),
        );
      }
    }
  }

  void _showCancelNoShowConfirmation(
    String requestId,
    Map<String, dynamic> data,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Cancel Request',
          style: GoogleFonts.roboto(
            fontWeight: FontWeight.bold,
            color: Colors.red,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Are you sure you want to cancel this borrow request due to borrower no-show?',
              style: GoogleFonts.roboto(fontSize: 14),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber,
                    color: Colors.orange.shade700,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'This action cannot be undone.',
                      style: GoogleFonts.roboto(
                        fontSize: 12,
                        color: Colors.orange.shade700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Back', style: GoogleFonts.roboto(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _handleCancelNoShow(requestId, data);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2D2D2D),
              foregroundColor: Colors.white,
            ),
            child: Text('Cancel Request', style: GoogleFonts.roboto()),
          ),
        ],
      ),
    );
  }

  Future<void> _handleCancelNoShow(
    String requestId,
    Map<String, dynamic> data,
  ) async {
    try {
      await _firestore.collection('borrow_requests').doc(requestId).update({
        'status': 'cancelled_no_show',
        'cancelledAt': FieldValue.serverTimestamp(),
      });

      // Send cancellation message to chat
      await _sendCancellationToChat(data);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Request cancelled due to no-show.'),
            backgroundColor: const Color(0xFF2D2D2D),
          ),
        );
      }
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

  // Check if due date is within 1 day (for extension button visibility)
  bool _isDueDateNear(DateTime returnDate) {
    final now = DateTime.now();
    final difference = returnDate.difference(now);
    // Show extension button if due date is within 1 day (24 hours) or already past
    return difference.inHours <= 24;
  }

  void _showEarlyReturnConfirmation(
    String requestId,
    Map<String, dynamic> data,
  ) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Color(0xFFF5F5F7),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.assignment_return,
                  size: 32,
                  color: Color(0xFF2D2D2D),
                ),
              ),
              const SizedBox(height: 20),
              // Title
              Text(
                'Return Book',
                style: GoogleFonts.roboto(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF2D2D2D),
                ),
              ),
              const SizedBox(height: 12),
              // Subtitle
              Text(
                'Are you sure you want to return "${data['bookTitle']}" now?',
                style: GoogleFonts.roboto(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              // Info Box
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F5F7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 20,
                      color: Colors.grey.shade700,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'A return invoice will be sent to the chat.',
                        style: GoogleFonts.roboto(
                          fontSize: 13,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // Buttons
              Row(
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
                        Navigator.pop(context);
                        await _handleEarlyReturn(requestId, data);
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
                        style: GoogleFonts.roboto(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleEarlyReturn(
    String requestId,
    Map<String, dynamic> data,
  ) async {
    try {
      final returnTime = DateTime.now();

      // Update request status
      await _firestore.collection('borrow_requests').doc(requestId).update({
        'status': 'returned',
        'returnedAt': FieldValue.serverTimestamp(),
      });

      // Send return invoice to chat
      await _sendInvoiceToChat(data, 'return', returnTime);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Book return confirmed! Thank you for using BookLink.',
              style: GoogleFonts.roboto(),
            ),
            backgroundColor: const Color(0xFF2D2D2D),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );

        // Show review dialog after successful return
        await _showReviewDialog(requestId, data);
      }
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

  Future<void> _showReviewDialog(
    String requestId,
    Map<String, dynamic> data,
  ) async {
    // Check if user already submitted a review for this request
    final existingReview = await _firestore
        .collection('reviews')
        .where('borrowRequestId', isEqualTo: requestId)
        .get();

    if (existingReview.docs.isNotEmpty) {
      // User already submitted a review
      return;
    }

    final currentUser = _authService.currentUser;
    if (currentUser == null) return;

    // Get current user's profile info
    final userDoc = await _firestore
        .collection('users')
        .doc(currentUser.uid)
        .get();
    final userData = userDoc.data();
    final reviewerName =
        '${userData?['firstName'] ?? ''} ${userData?['lastName'] ?? ''}'.trim();
    final reviewerProfileImage = userData?['profileImageUrl'];

    if (!mounted) return;

    int selectedRating = 0;
    final commentController = TextEditingController();
    bool isSubmitting = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text(
              'Leave a Review',
              style: GoogleFonts.roboto(fontWeight: FontWeight.bold),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'How was your experience borrowing "${data['bookTitle']}"?',
                    style: GoogleFonts.roboto(
                      fontSize: 14,
                      color: Colors.grey.shade700,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Star Rating
                  Center(
                    child: Row(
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
                              color: Colors.amber,
                              size: 36,
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      selectedRating > 0
                          ? _getRatingText(selectedRating)
                          : 'Tap to rate',
                      style: GoogleFonts.roboto(
                        fontSize: 14,
                        color: selectedRating > 0
                            ? Colors.black
                            : Colors.grey.shade600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Comment Field
                  TextField(
                    controller: commentController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: 'Comment (optional)',
                      hintText: 'Share your experience...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Skip',
                  style: GoogleFonts.roboto(color: Colors.grey),
                ),
              ),
              ElevatedButton(
                onPressed: selectedRating == 0 || isSubmitting
                    ? null
                    : () async {
                        setDialogState(() {
                          isSubmitting = true;
                        });

                        try {
                          await _firestore.collection('reviews').add({
                            'bookId': data['bookId'],
                            'bookOwnerId': data['bookOwnerId'],
                            'borrowRequestId': requestId,
                            'reviewerId': currentUser.uid,
                            'reviewerName': reviewerName.isNotEmpty
                                ? reviewerName
                                : 'Anonymous',
                            'reviewerProfileImage': reviewerProfileImage,
                            'rating': selectedRating,
                            'comment': commentController.text.trim(),
                            'createdAt': FieldValue.serverTimestamp(),
                          });

                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Thank you for your review!'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        } catch (e) {
                          setDialogState(() {
                            isSubmitting = false;
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Error submitting review: ${e.toString()}',
                              ),
                              backgroundColor: const Color(0xFF2D2D2D),
                            ),
                          );
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                ),
                child: isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      )
                    : Text('Submit', style: GoogleFonts.roboto()),
              ),
            ],
          );
        },
      ),
    );

    commentController.dispose();
  }

  String _getRatingText(int rating) {
    switch (rating) {
      case 1:
        return 'Poor';
      case 2:
        return 'Fair';
      case 3:
        return 'Good';
      case 4:
        return 'Very Good';
      case 5:
        return 'Excellent';
      default:
        return '';
    }
  }

  Future<void> _sendInvoiceToChat(
    Map<String, dynamic> data,
    String type,
    DateTime timestamp,
  ) async {
    final borrowerId = data['borrowerId'];
    final bookOwnerId = data['bookOwnerId'];
    final chatroomId = '${bookOwnerId}_${borrowerId}_${data['bookId']}';

    final borrowDate = (data['borrowDate'] as Timestamp?)?.toDate();
    final returnDate = (data['returnDate'] as Timestamp?)?.toDate();

    String invoiceMessage;
    if (type == 'handover') {
      invoiceMessage =
          '''HANDOVER CONFIRMATION
------------------------
Book: ${data['bookTitle']}
Borrower: ${data['borrowerName']}
Email: ${data['borrowerEmail']}
------------------------
Borrow Date: ${_formatDateTime(borrowDate)}
Return Date: ${_formatDateTime(returnDate)}
Handed Over: ${_formatDateTime(timestamp)}
------------------------
Book has been handed over to borrower.
Please return by the scheduled date.''';
    } else {
      invoiceMessage =
          '''RETURN CONFIRMATION
------------------------
Book: ${data['bookTitle']}
Borrower: ${data['borrowerName']}
Email: ${data['borrowerEmail']}
------------------------
Borrow Date: ${_formatDateTime(borrowDate)}
Original Due: ${_formatDateTime(returnDate)}
Returned: ${_formatDateTime(timestamp)}
------------------------
Book has been returned successfully.
Thank you for using BookLink!''';
    }

    await _firestore
        .collection('chatrooms')
        .doc(chatroomId)
        .collection('messages')
        .add({
          'senderId': 'system',
          'text': invoiceMessage,
          'timestamp': FieldValue.serverTimestamp(),
          'isInvoice': true,
        });

    // Update last message
    await _firestore.collection('chatrooms').doc(chatroomId).update({
      'lastMessage': type == 'handover'
          ? 'Handover Confirmation'
          : 'Return Confirmation',
      'lastMessageTime': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _sendCancellationToChat(Map<String, dynamic> data) async {
    final borrowerId = data['borrowerId'];
    final bookOwnerId = data['bookOwnerId'];
    final chatroomId = '${bookOwnerId}_${borrowerId}_${data['bookId']}';

    final message =
        '''REQUEST CANCELLED
------------------------
Book: ${data['bookTitle']}
------------------------
This borrow request has been cancelled due to borrower no-show.

The borrower did not appear within 1 hour of the scheduled pickup time.''';

    await _firestore
        .collection('chatrooms')
        .doc(chatroomId)
        .collection('messages')
        .add({
          'senderId': 'system',
          'text': message,
          'timestamp': FieldValue.serverTimestamp(),
          'isCancellation': true,
        });

    await _firestore.collection('chatrooms').doc(chatroomId).update({
      'lastMessage': 'Request Cancelled',
      'lastMessageTime': FieldValue.serverTimestamp(),
    });
  }

  String _formatDateTime(DateTime? date) {
    if (date == null) return 'N/A';
    return '${date.month}/${date.day}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  void _showExtensionRequestDialog(
    String requestId,
    Map<String, dynamic> data,
  ) {
    final currentReturnDate = (data['returnDate'] as Timestamp?)?.toDate();
    if (currentReturnDate == null) return;

    final newReturnDateController = TextEditingController();
    final extensionNoteController = TextEditingController();
    DateTime? newReturnDate;

    // Max extension is 7 days from current return date
    final maxExtensionDate = currentReturnDate.add(const Duration(days: 7));

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Request Extension',
          style: GoogleFonts.roboto(fontWeight: FontWeight.bold),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Current return date: ${currentReturnDate.month}/${currentReturnDate.day}/${currentReturnDate.year}',
                style: GoogleFonts.roboto(
                  fontSize: 14,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: newReturnDateController,
                readOnly: true,
                decoration: InputDecoration(
                  labelText: 'New Return Date',
                  hintText: 'Select new date',
                  helperText:
                      'Max: ${maxExtensionDate.month}/${maxExtensionDate.day}/${maxExtensionDate.year}',
                  prefixIcon: const Icon(Icons.event),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: currentReturnDate.add(const Duration(days: 1)),
                    firstDate: currentReturnDate.add(const Duration(days: 1)),
                    lastDate: maxExtensionDate,
                  );
                  if (date != null) {
                    newReturnDate = date;
                    newReturnDateController.text =
                        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
                  }
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: extensionNoteController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Reason for Extension',
                  hintText: 'Why do you need more time?',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: GoogleFonts.roboto(color: Colors.grey),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              if (newReturnDate == null ||
                  extensionNoteController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please fill in all fields'),
                    backgroundColor: const Color(0xFF2D2D2D),
                  ),
                );
                return;
              }

              try {
                await _firestore
                    .collection('borrow_requests')
                    .doc(requestId)
                    .update({
                      'extensionRequested': true,
                      'extensionRequestedDate': FieldValue.serverTimestamp(),
                      'newReturnDate': Timestamp.fromDate(newReturnDate!),
                      'extensionNote': extensionNoteController.text.trim(),
                      'extensionStatus': 'pending',
                    });

                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Extension request sent!'),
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
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2D2D2D),
              foregroundColor: Colors.white,
            ),
            child: Text('Submit', style: GoogleFonts.roboto()),
          ),
        ],
      ),
    );
  }

  void _showApproveConfirmation(String requestId, Map<String, dynamic> data) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F5F7),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_outline,
                  size: 32,
                  color: Color(0xFF2D2D2D),
                ),
              ),
              const SizedBox(height: 20),
              // Title
              Text(
                'Approve Borrow Request',
                style: GoogleFonts.roboto(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF2D2D2D),
                ),
              ),
              const SizedBox(height: 12),
              // Subtitle
              Text(
                'Are you sure you want to approve this borrow request?',
                style: GoogleFonts.roboto(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              // Info Box
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F5F7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.chat_bubble_outline,
                          size: 18,
                          color: Colors.grey.shade700,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'A chatroom will be created',
                            style: GoogleFonts.roboto(
                              fontSize: 13,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(
                          Icons.person_outline,
                          size: 18,
                          color: Colors.grey.shade700,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'You can chat with ${data['borrowerName']}',
                            style: GoogleFonts.roboto(
                              fontSize: 13,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // Buttons
              Row(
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
                        Navigator.pop(context);
                        await _handleRequestResponse(
                          requestId,
                          'approved',
                          data,
                        );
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
                        style: GoogleFonts.roboto(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showExtensionApproveConfirmation(
    String requestId,
    Map<String, dynamic> data,
  ) {
    final newReturnDate = (data['newReturnDate'] as Timestamp?)?.toDate();
    final currentReturnDate = (data['returnDate'] as Timestamp?)?.toDate();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Approve Extension',
          style: GoogleFonts.roboto(fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Are you sure you want to approve this extension request?',
              style: GoogleFonts.roboto(fontSize: 14),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Current return: ${currentReturnDate != null ? '${currentReturnDate.month}/${currentReturnDate.day}/${currentReturnDate.year}' : 'N/A'}',
                    style: GoogleFonts.roboto(
                      fontSize: 13,
                      color: Colors.blue.shade700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'New return: ${newReturnDate != null ? '${newReturnDate.month}/${newReturnDate.day}/${newReturnDate.year}' : 'N/A'}',
                    style: GoogleFonts.roboto(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue.shade700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber,
                    color: Colors.orange.shade700,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Other pending borrow dates may be shifted',
                      style: GoogleFonts.roboto(
                        fontSize: 12,
                        color: Colors.orange.shade800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: GoogleFonts.roboto(color: Colors.grey),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _handleExtensionResponse(requestId, true, data);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2D2D2D),
              foregroundColor: Colors.white,
            ),
            child: Text('Approve', style: GoogleFonts.roboto()),
          ),
        ],
      ),
    );
  }

  Future<void> _handleExtensionResponse(
    String requestId,
    bool approved,
    Map<String, dynamic> requestData,
  ) async {
    try {
      if (approved) {
        final newReturnDate = (requestData['newReturnDate'] as Timestamp?)
            ?.toDate();
        final currentReturnDate = (requestData['returnDate'] as Timestamp?)
            ?.toDate();

        if (newReturnDate != null && currentReturnDate != null) {
          // Calculate the number of days to shift
          final shiftDays = newReturnDate.difference(currentReturnDate).inDays;

          // Update the request with new return date
          await _firestore.collection('borrow_requests').doc(requestId).update({
            'extensionStatus': 'approved',
            'returnDate': requestData['newReturnDate'],
            'extensionApprovedAt': FieldValue.serverTimestamp(),
          });

          // Shift waitlist dates for pending requests on this book
          await _shiftWaitlistDates(requestData['bookId'], shiftDays);
        }
      } else {
        // Declined
        await _firestore.collection('borrow_requests').doc(requestId).update({
          'extensionStatus': 'declined',
          'extensionDeclinedAt': FieldValue.serverTimestamp(),
        });
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              approved
                  ? 'Extension approved! Waitlist dates shifted.'
                  : 'Extension declined',
            ),
            backgroundColor: approved ? Colors.green : Colors.red,
          ),
        );
      }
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

  Future<void> _shiftWaitlistDates(String bookId, int shiftDays) async {
    if (shiftDays <= 0) return;

    try {
      // Get all pending requests for this book
      final pendingRequests = await _firestore
          .collection('borrow_requests')
          .where('bookId', isEqualTo: bookId)
          .where('status', isEqualTo: 'pending')
          .get();

      // Shift dates for each pending request
      final batch = _firestore.batch();

      for (var doc in pendingRequests.docs) {
        final data = doc.data();
        final borrowDate = (data['borrowDate'] as Timestamp?)?.toDate();
        final returnDate = (data['returnDate'] as Timestamp?)?.toDate();

        if (borrowDate != null && returnDate != null) {
          final newBorrowDate = borrowDate.add(Duration(days: shiftDays));
          final newReturnDate = returnDate.add(Duration(days: shiftDays));

          batch.update(doc.reference, {
            'borrowDate': Timestamp.fromDate(newBorrowDate),
            'returnDate': Timestamp.fromDate(newReturnDate),
            'datesShiftedBy': shiftDays,
            'datesShiftedAt': FieldValue.serverTimestamp(),
          });
        }
      }

      await batch.commit();
    } catch (e) {
      debugPrint('Error shifting waitlist dates: $e');
    }
  }
}
