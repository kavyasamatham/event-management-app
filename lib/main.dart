import 'package:flutter/material.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:url_launcher/url_launcher.dart';

import 'firebase_options.dart';







Future<void> main() async {

  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(

    options: DefaultFirebaseOptions.currentPlatform,

  );

  await FirebaseAuth.instance.signInAnonymously();
  runApp(const EventManagementApp());

}







const purple = Color(0xFF6558D3);



const pageBackground = Color(0xFFF7F7FC);







class EventManagementApp extends StatelessWidget {



  const EventManagementApp({super.key});







  @override



  Widget build(BuildContext context) {



    return MaterialApp(



      debugShowCheckedModeBanner: false,



      title: 'Event Management App',



      theme: ThemeData(



        useMaterial3: true,



        colorScheme: ColorScheme.fromSeed(seedColor: purple),



        scaffoldBackgroundColor: pageBackground,



        appBarTheme: const AppBarTheme(backgroundColor: pageBackground),



      ),



      home: const MainScreen(),



    );



  }



}







class Event {



  final String id;



  final String title;



  final String category;



  final String date;



  final String location;



  final String description;



  final String image;



  final int price;







  const Event({



    required this.id,



    required this.title,



    required this.category,



    required this.date,



    required this.location,



    required this.description,



    required this.image,



    required this.price,



  });



}







const events = <Event>[



  Event(



    id: 'EVT101',



    title: 'Tech Innovation Summit',



    category: 'Technology',



    date: '25 October 2026',



    location: 'Hyderabad',



    description: 'Explore new technologies, attend expert talks, and connect with students and professionals.',



    image: 'https://images.unsplash.com/photo-1540575467063-178a50c2df87?w=900',



    price: 499,



  ),



  Event(



    id: 'EVT102',



    title: 'Music Festival',



    category: 'Music',



    date: '2 November 2026',



    location: 'Vijayawada',



    description: 'Enjoy live music, exciting performances, and an unforgettable festival experience.',



    image: 'https://images.unsplash.com/photo-1459749411175-04bf5292ceea?w=900',



    price: 299,



  ),



  Event(



    id: 'EVT103',



    title: 'Creative Art Workshop',



    category: 'Workshop',



    date: '10 November 2026',



    location: 'Bhimavaram',



    description: 'Discover your creativity and learn new artistic skills in an interactive workshop.',



    image: 'https://images.unsplash.com/photo-1513364776144-60967b0f800f?w=900',



    price: 199,



  ),



  Event(



    id: 'EVT104',



    title: 'Startup Networking Meet',



    category: 'Business',



    date: '18 November 2026',



    location: 'Visakhapatnam',



    description: 'Meet founders, share ideas, and learn about building and growing new businesses.',



    image: 'https://images.unsplash.com/photo-1511795409834-ef04bbd61622?w=900',



    price: 399,



  ),



  Event(



    id: 'EVT105',



    title: 'Design & Creativity Day',



    category: 'Workshop',



    date: '28 November 2026',



    location: 'Rajahmundry',



    description: 'Take part in hands-on creative sessions and discover new design techniques.',



    image: 'https://images.unsplash.com/photo-1513364776144-60967b0f800f?w=900',



    price: 249,



  ),



];







class Booking {



  final String bookingId;



  final Event event;



  final int quantity;



  final int total;



  final List<String> seats;



  final DateTime bookedAt;







  Booking({



    required this.bookingId,



    required this.event,



    required this.quantity,



    required this.total,



    required this.seats,



    required this.bookedAt,



  });



}







class MainScreen extends StatefulWidget {



  const MainScreen({super.key});







  @override



  State<MainScreen> createState() => _MainScreenState();



}







class _MainScreenState extends State<MainScreen> {
  int selectedIndex = 0;
  final List<Booking> bookings = [];
  final Set<String> favoriteIds = {};

  @override
  void initState() {
    super.initState();
    _loadBookings();
  }

  Future<void> _loadBookings() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users').doc(user.uid).collection('bookings')
          .orderBy('bookedAt', descending: true).get();
      final loaded = <Booking>[];
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final eventId = data['eventId'] as String?;
        final matching = events.where((event) => event.id == eventId);
        if (matching.isEmpty) continue;
        loaded.add(Booking(
          bookingId: data['bookingId'] as String? ?? doc.id,
          event: matching.first,
          quantity: (data['quantity'] as num?)?.toInt() ?? 0,
          total: (data['total'] as num?)?.toInt() ?? 0,
          seats: List<String>.from(data['seats'] ?? const <String>[]),
          bookedAt: (data['bookedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        ));
      }
      if (mounted) setState(() { bookings..clear()..addAll(loaded); });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not load saved bookings: $error')),
        );
      }
    }
  }

  Future<void> _saveBooking(Booking booking) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('No signed-in user. Please restart the app.');
    await FirebaseFirestore.instance
        .collection('users').doc(user.uid).collection('bookings')
        .doc(booking.bookingId).set({
      'bookingId': booking.bookingId,
      'eventId': booking.event.id,
      'eventTitle': booking.event.title,
      'eventDate': booking.event.date,
      'eventLocation': booking.event.location,
      'quantity': booking.quantity,
      'total': booking.total,
      'seats': booking.seats,
      'bookedAt': Timestamp.fromDate(booking.bookedAt),
      'userId': user.uid,
    });
  }

  Future<void> openEvent(Event event) async {
    final booking = await Navigator.push<Booking>(
      context,
      MaterialPageRoute(builder: (_) => EventDetailsScreen(event: event)),
    );
    if (booking == null || !mounted) return;
    try {
      await _saveBooking(booking);
      if (!mounted) return;
      setState(() => bookings.insert(0, booking));
      await Navigator.push<void>(context, MaterialPageRoute(
        builder: (_) => TicketSuccessScreen(booking: booking),
      ));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Booking could not be saved to Firestore: $error'),
      ));
    }
  }

  void toggleFavorite(Event event) {



    setState(() {



      if (favoriteIds.contains(event.id)) {



        favoriteIds.remove(event.id);



      } else {



        favoriteIds.add(event.id);



      }



    });



  }







  @override



  Widget build(BuildContext context) {



    final pages = <Widget>[



      HomeScreen(



        favoriteIds: favoriteIds,



        onFavorite: toggleFavorite,



        onOpenEvent: openEvent,



      ),



      BookingsScreen(bookings: bookings, onViewTicket: (booking) {



        Navigator.push<void>(context, MaterialPageRoute(



          builder: (_) => TicketSuccessScreen(booking: booking),



        ));



      }),



      FavoritesScreen(



        favoriteEvents: events.where((e) => favoriteIds.contains(e.id)).toList(),



        favoriteIds: favoriteIds,



        onFavorite: toggleFavorite,



        onOpenEvent: openEvent,



      ),



      const ProfileScreen(),



    ];







    return Scaffold(



      body: IndexedStack(index: selectedIndex, children: pages),



      bottomNavigationBar: NavigationBar(



        selectedIndex: selectedIndex,



        onDestinationSelected: (index) => setState(() => selectedIndex = index),



        destinations: const [



          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),



          NavigationDestination(icon: Icon(Icons.confirmation_num_outlined), selectedIcon: Icon(Icons.confirmation_num), label: 'Bookings'),



          NavigationDestination(icon: Icon(Icons.favorite_border), selectedIcon: Icon(Icons.favorite), label: 'Favourites'),



          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),



        ],



      ),



    );



  }



}







class HomeScreen extends StatefulWidget {



  final Set<String> favoriteIds;



  final ValueChanged<Event> onFavorite;



  final ValueChanged<Event> onOpenEvent;







  const HomeScreen({super.key, required this.favoriteIds, required this.onFavorite, required this.onOpenEvent});







  @override



  State<HomeScreen> createState() => _HomeScreenState();



}







class _HomeScreenState extends State<HomeScreen> {



  final TextEditingController searchController = TextEditingController();



  String selectedCategory = 'All';



  final categories = const ['All', 'Technology', 'Music', 'Workshop', 'Business'];







  @override



  void dispose() {



    searchController.dispose();



    super.dispose();



  }







  @override



  Widget build(BuildContext context) {



    final query = searchController.text.trim().toLowerCase();



    final filteredEvents = events.where((event) {



      final matchesSearch = event.title.toLowerCase().contains(query) ||



          event.location.toLowerCase().contains(query) || event.category.toLowerCase().contains(query);



      final matchesCategory = selectedCategory == 'All' || event.category == selectedCategory;



      return matchesSearch && matchesCategory;



    }).toList();







    return SafeArea(



      child: ListView(



        padding: const EdgeInsets.all(20),



        children: [



          const Text('HELLO, EVENT LOVER!', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w600, letterSpacing: 1)),



          const SizedBox(height: 7),



          const Text('Discover Events', style: TextStyle(fontSize: 29, fontWeight: FontWeight.bold)),



          const SizedBox(height: 6),



          const Text('Find experiences worth remembering.'),



          const SizedBox(height: 20),



          TextField(



            controller: searchController,



            onChanged: (_) => setState(() {}),



            decoration: InputDecoration(



              hintText: 'Search events, categories or cities',



              prefixIcon: const Icon(Icons.search),



              suffixIcon: searchController.text.isEmpty ? null : IconButton(



                icon: const Icon(Icons.close),



                onPressed: () { searchController.clear(); setState(() {}); },



              ),



              filled: true,



              fillColor: Colors.white,



              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),



            ),



          ),



          const SizedBox(height: 18),



          SizedBox(



            height: 42,



            child: ListView.separated(



              scrollDirection: Axis.horizontal,



              itemCount: categories.length,



              separatorBuilder: (_, __) => const SizedBox(width: 8),



              itemBuilder: (context, index) {



                final category = categories[index];



                return ChoiceChip(



                  label: Text(category),



                  selected: selectedCategory == category,



                  onSelected: (_) => setState(() => selectedCategory = category),



                );



              },



            ),



          ),



          const SizedBox(height: 22),



          Row(children: [



            const Expanded(child: Text('Upcoming Events', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold))),



            Text('${filteredEvents.length} events', style: const TextStyle(color: Colors.grey)),



          ]),



          const SizedBox(height: 12),



          if (filteredEvents.isEmpty)



            const Padding(



              padding: EdgeInsets.symmetric(vertical: 45),



              child: Column(children: [Icon(Icons.event_busy, size: 55, color: Colors.grey), SizedBox(height: 10), Text('No events found. Try another search.')]),



            )



          else



            for (final event in filteredEvents)



              EventCard(



                event: event,



                isFavorite: widget.favoriteIds.contains(event.id),



                onFavorite: () => widget.onFavorite(event),



                onTap: () => widget.onOpenEvent(event),



              ),



        ],



      ),



    );



  }



}







class EventCard extends StatelessWidget {



  final Event event;



  final bool isFavorite;



  final VoidCallback onFavorite;



  final VoidCallback onTap;







  const EventCard({super.key, required this.event, required this.isFavorite, required this.onFavorite, required this.onTap});







  @override



  Widget build(BuildContext context) {



    return Card(



      margin: const EdgeInsets.only(bottom: 18),



      clipBehavior: Clip.antiAlias,



      color: Colors.white,



      elevation: 1,



      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [



        Stack(children: [



          Image.network(event.image, height: 175, width: double.infinity, fit: BoxFit.cover,



            errorBuilder: (_, __, ___) => Container(height: 175, color: Colors.deepPurple.shade100, child: const Center(child: Icon(Icons.event, size: 60)))),



          Positioned(top: 10, right: 10, child: Material(



            color: Colors.white,



            shape: const CircleBorder(),



            child: IconButton(onPressed: onFavorite, icon: Icon(isFavorite ? Icons.favorite : Icons.favorite_border, color: isFavorite ? Colors.red : purple), tooltip: isFavorite ? 'Remove favourite' : 'Add favourite'),



          )),



        ]),



        Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [



          Text(event.category.toUpperCase(), style: const TextStyle(color: purple, fontWeight: FontWeight.bold, letterSpacing: 1)),



          const SizedBox(height: 6),



          Text(event.title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),



          const SizedBox(height: 8),



          Text('📅  ${event.date}'),



          const SizedBox(height: 5),



          Text('📍  ${event.location}'),



          const SizedBox(height: 12),



          Row(children: [



            Text('₹${event.price}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),



            const Text(' / ticket', style: TextStyle(color: Colors.grey)),



            const Spacer(),



            FilledButton(onPressed: onTap, child: const Text('View Event')),



          ]),



        ])),



      ]),



    );



  }



}







class EventDetailsScreen extends StatelessWidget {



  final Event event;



  const EventDetailsScreen({super.key, required this.event});







  @override



  Widget build(BuildContext context) {



    return Scaffold(



      appBar: AppBar(title: const Text('Event Details')),



      body: ListView(padding: const EdgeInsets.all(20), children: [



        ClipRRect(borderRadius: BorderRadius.circular(18), child: Image.network(event.image, height: 230, fit: BoxFit.cover,



          errorBuilder: (_, __, ___) => Container(height: 230, color: Colors.deepPurple.shade100, child: const Icon(Icons.event, size: 70)))),



        const SizedBox(height: 20),



        Text(event.title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),



        const SizedBox(height: 12),



        DetailRow(icon: Icons.calendar_month, text: event.date),



        DetailRow(icon: Icons.location_on_outlined, text: event.location),



        DetailRow(icon: Icons.category_outlined, text: event.category),



        const SizedBox(height: 18),



        const Text('About this event', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),



        const SizedBox(height: 8),



        Text(event.description, style: const TextStyle(fontSize: 16, height: 1.5)),



        const SizedBox(height: 22),



        Text('₹${event.price} per ticket', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),



        const SizedBox(height: 18),



        SizedBox(height: 52, child: FilledButton.icon(



          onPressed: () => Navigator.push<Booking>(context, MaterialPageRoute(builder: (_) => BookingScreen(event: event))).then((booking) {



            if (booking != null && context.mounted) Navigator.pop(context, booking);



          }),



          icon: const Icon(Icons.confirmation_num_outlined), label: const Text('Book Tickets'),



        )),



      ]),



    );



  }



}







class DetailRow extends StatelessWidget {



  final IconData icon;



  final String text;



  const DetailRow({super.key, required this.icon, required this.text});







  @override



  Widget build(BuildContext context) => Padding(



    padding: const EdgeInsets.only(bottom: 10),



    child: Row(children: [Icon(icon, color: purple, size: 21), const SizedBox(width: 10), Expanded(child: Text(text))]),



  );



}







class BookingScreen extends StatefulWidget {



  final Event event;



  const BookingScreen({super.key, required this.event});







  @override



  State<BookingScreen> createState() => _BookingScreenState();



}







class _BookingScreenState extends State<BookingScreen> {



  final Set<String> selectedSeats = {};



  bool termsAccepted = true;







  // Demo seats already taken by other visitors.



  final Set<String> bookedSeats = {'A3', 'B4', 'B5', 'C2', 'D7', 'E4', 'F6'};







  @override



  Widget build(BuildContext context) {



    final quantity = selectedSeats.length;



    final total = widget.event.price * quantity;



    const rows = ['A', 'B', 'C', 'D', 'E', 'F'];



    const seatsPerRow = 8;







    return Scaffold(



      appBar: AppBar(title: const Text('Choose Your Seats')),



      body: SafeArea(



        child: ListView(



          padding: const EdgeInsets.all(18),



          children: [



            Text(widget.event.title,



                style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),



            const SizedBox(height: 6),



            Text('${widget.event.date} • ${widget.event.location}',



                style: const TextStyle(color: Colors.grey)),



            const SizedBox(height: 20),



            Container(



              width: double.infinity,



              padding: const EdgeInsets.symmetric(vertical: 12),



              decoration: BoxDecoration(



                color: Colors.blueGrey.shade100,



                borderRadius: const BorderRadius.vertical(



                  top: Radius.circular(70),



                  bottom: Radius.circular(8),



                ),



              ),



              child: const Text('SCREEN THIS WAY',



                  textAlign: TextAlign.center,



                  style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 2)),



            ),



            const SizedBox(height: 22),



            const Row(



              mainAxisAlignment: MainAxisAlignment.center,



              children: [



                SeatLegend(color: Color(0xFFE0E0E0), label: 'Available'),



                SizedBox(width: 12),



                SeatLegend(color: purple, label: 'Selected'),



                SizedBox(width: 12),



                SeatLegend(color: Colors.grey, label: 'Booked'),



              ],



            ),



            const SizedBox(height: 20),



            for (final row in rows)



              Padding(



                padding: const EdgeInsets.only(bottom: 9),



                child: Row(



                  children: [



                    SizedBox(



                      width: 20,



                      child: Text(row, style: const TextStyle(fontWeight: FontWeight.bold)),



                    ),



                    Expanded(



                      child: GridView.builder(



                        shrinkWrap: true,



                        physics: const NeverScrollableScrollPhysics(),



                        itemCount: seatsPerRow,



                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(



                          crossAxisCount: seatsPerRow,



                          crossAxisSpacing: 5,



                          mainAxisSpacing: 5,



                          childAspectRatio: 0.9,



                        ),



                        itemBuilder: (context, index) {



                          final seat = '$row${index + 1}';



                          final isBooked = bookedSeats.contains(seat);



                          final isSelected = selectedSeats.contains(seat);



                          return InkWell(



                            borderRadius: BorderRadius.circular(6),



                            onTap: isBooked



                                ? null



                                : () {



                                    setState(() {



                                      if (isSelected) {



                                        selectedSeats.remove(seat);



                                      } else if (selectedSeats.length < 6) {



                                        selectedSeats.add(seat);



                                      } else {



                                        ScaffoldMessenger.of(context).showSnackBar(



                                          const SnackBar(content: Text('You can select up to 6 seats.')),



                                        );



                                      }



                                    });



                                  },



                            child: Container(



                              alignment: Alignment.center,



                              decoration: BoxDecoration(



                                color: isBooked



                                    ? Colors.grey.shade500



                                    : isSelected



                                        ? purple



                                        : Colors.grey.shade200,



                                borderRadius: BorderRadius.circular(6),



                                border: Border.all(



                                  color: isSelected ? purple : Colors.grey.shade300,



                                ),



                              ),



                              child: Text(



                                '${index + 1}',



                                style: TextStyle(



                                  fontSize: 11,



                                  fontWeight: FontWeight.bold,



                                  color: isBooked || isSelected ? Colors.white : Colors.black87,



                                ),



                              ),



                            ),



                          );



                        },



                      ),



                    ),



                    const SizedBox(width: 4),



                  ],



                ),



              ),



            const SizedBox(height: 12),



            Text(



              selectedSeats.isEmpty



                  ? 'Select your seats above (maximum 6).'



                  : 'Selected seats: ${selectedSeats.toList()..sort()}',



              style: const TextStyle(fontWeight: FontWeight.w600),



            ),



            const SizedBox(height: 18),



            Card(



              color: Colors.white,



              child: Padding(



                padding: const EdgeInsets.all(16),



                child: Column(



                  children: [



                    Row(children: [



                      const Expanded(child: Text('Price per seat')),



                      Text('₹${widget.event.price}'),



                    ]),



                    const SizedBox(height: 10),



                    Row(children: [



                      const Expanded(child: Text('Seats selected')),



                      Text('$quantity'),



                    ]),



                    const Divider(height: 24),



                    Row(children: [



                      const Expanded(



                        child: Text('Total amount',



                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),



                      ),



                      Text('₹$total',



                          style: const TextStyle(



                            fontSize: 23,



                            color: purple,



                            fontWeight: FontWeight.bold,



                          )),



                    ]),



                  ],



                ),



              ),



            ),



            CheckboxListTile(



              contentPadding: EdgeInsets.zero,



              value: termsAccepted,



              onChanged: (value) => setState(() => termsAccepted = value ?? false),



              title: const Text('I have checked the event and seat details.'),



              controlAffinity: ListTileControlAffinity.leading,



            ),



            Container(



              padding: const EdgeInsets.all(12),



              decoration: BoxDecoration(



                color: Colors.amber.shade50,



                borderRadius: BorderRadius.circular(12),



              ),



              child: const Text(



                'Demo checkout only: seats and bookings are not saved to a server, and no real payment is taken.',



                style: TextStyle(fontSize: 12),



              ),



            ),



            const SizedBox(height: 14),



            SizedBox(



              height: 52,



              child: FilledButton(



                onPressed: quantity == 0 || !termsAccepted



                    ? null



                    : () {



                        final seats = selectedSeats.toList()..sort();



                        final booking = Booking(



                          bookingId: 'EM${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',



                          event: widget.event,



                          quantity: quantity,



                          total: total,



                          seats: seats,



                          bookedAt: DateTime.now(),



                        );



                        Navigator.pop(context, booking);



                      },



                child: Text(quantity == 0



                    ? 'Select seats to continue'



                    : 'Confirm Seats • ₹$total'),



              ),



            ),



          ],



        ),



      ),



    );



  }



}







class SeatLegend extends StatelessWidget {



  final Color color;



  final String label;







  const SeatLegend({super.key, required this.color, required this.label});







  @override



  Widget build(BuildContext context) => Row(



        mainAxisSize: MainAxisSize.min,



        children: [



          Container(



            width: 13,



            height: 13,



            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),



          ),



          const SizedBox(width: 4),



          Text(label, style: const TextStyle(fontSize: 11)),



        ],



      );



}







class TicketSuccessScreen extends StatelessWidget {



  final Booking booking;



  const TicketSuccessScreen({super.key, required this.booking});



  Future<void> _shareOnWhatsApp(BuildContext context) async {

    final event = booking.event;

    final message = [

      '🎟️ *Event Management App — Booking Ticket*',

      '',

      '*Event:* ${event.title}',

      '*Date:* ${event.date}',

      '*Venue:* ${event.location}',

      '*Tickets:* ${booking.quantity}',

      '*Seats:* ${booking.seats.join(', ')}',

      '*Total:* ₹${booking.total}',

      '*Booking ID:* ${booking.bookingId}',

      '',

      'Please keep this booking information for reference.',

      'Demo ticket only — no real payment or entry validation is provided.',

    ].join('\n');



    final uri = Uri.parse(

      'https://wa.me/?text=${Uri.encodeComponent(message)}',

    );



    try {

      final launched = await launchUrl(uri);

      if (!launched && context.mounted) {

        ScaffoldMessenger.of(context).showSnackBar(

          const SnackBar(content: Text('Could not open WhatsApp.')),

        );

      }

    } catch (_) {

      if (context.mounted) {

        ScaffoldMessenger.of(context).showSnackBar(

          const SnackBar(content: Text('Could not open WhatsApp.')),

        );

      }

    }

  }









  @override



  Widget build(BuildContext context) {



    final event = booking.event;



    return Scaffold(



      appBar: AppBar(title: const Text('Your Ticket')),



      body: ListView(padding: const EdgeInsets.all(22), children: [



        const SizedBox(height: 12),



        Container(padding: const EdgeInsets.all(22), decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(22)), child: Column(children: [



          Container(width: 76, height: 76, decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle), child: const Icon(Icons.check, color: Colors.white, size: 48)),



          const SizedBox(height: 16),



          const Text('Booking Successful!', textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF176B3A))),



          const SizedBox(height: 8),



          const Text('Your demo ticket has been issued.', textAlign: TextAlign.center),



        ])),



        const SizedBox(height: 20),



        Card(color: Colors.white, clipBehavior: Clip.antiAlias, child: Column(children: [



          Container(width: double.infinity, color: purple, padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [



            const Text('EVENT TICKET', style: TextStyle(color: Colors.white70, letterSpacing: 2, fontWeight: FontWeight.bold)),



            const SizedBox(height: 8),



            Text(event.title, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),



          ])),



          Padding(padding: const EdgeInsets.all(18), child: Column(children: [



            TicketInfo(label: 'DATE', value: event.date),



            TicketInfo(label: 'LOCATION', value: event.location),



            TicketInfo(label: 'TICKETS', value: '${booking.quantity}'),



            TicketInfo(label: 'SEATS', value: booking.seats.join(', ')),



            TicketInfo(label: 'TOTAL PAID', value: '₹${booking.total}'),



            TicketInfo(label: 'BOOKING ID', value: booking.bookingId),



            const Divider(height: 30),



            const Icon(Icons.qr_code_2, size: 100, color: Colors.black87),



            const SizedBox(height: 6),



            const Text('DEMO TICKET • NOT SCANNABLE', style: TextStyle(fontSize: 11, color: Colors.grey, letterSpacing: 1)),



            const SizedBox(height: 16),



            Container(width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14), decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.green.shade200)),



              child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.verified, color: Colors.green), SizedBox(width: 8), Flexible(child: Text('STATUS: BOOKING COMPLETED', style: TextStyle(color: Color(0xFF176B3A), fontWeight: FontWeight.bold)))])),



          ])),



        ])),



        const SizedBox(height: 16),



        const Text('This is a frontend demonstration. No real payment was processed and this ticket cannot be used for entry.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 12, height: 1.4)),



        const SizedBox(height: 18),



        SizedBox(

          height: 50,

          child: FilledButton.icon(

            onPressed: () => _shareOnWhatsApp(context),

            icon: const Icon(Icons.share),

            label: const Text('Share Ticket on WhatsApp'),

          ),

        ),

        const SizedBox(height: 12),

        SizedBox(

          height: 50,

          child: OutlinedButton(

            onPressed: () => Navigator.popUntil(context, (route) => route.isFirst),

            child: const Text('Back to Home'),

          ),

        ),



      ]),



    );



  }



}







class TicketInfo extends StatelessWidget {



  final String label;



  final String value;



  const TicketInfo({super.key, required this.label, required this.value});







  @override



  Widget build(BuildContext context) => Padding(



    padding: const EdgeInsets.only(bottom: 14),



    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [



      SizedBox(width: 105, child: Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 0.5))),



      const SizedBox(width: 10),



      Expanded(child: Text(value, textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w600))),



    ]),



  );



}







class BookingsScreen extends StatelessWidget {



  final List<Booking> bookings;



  final ValueChanged<Booking> onViewTicket;



  const BookingsScreen({super.key, required this.bookings, required this.onViewTicket});







  @override



  Widget build(BuildContext context) {



    return Scaffold(



      appBar: AppBar(title: const Text('My Bookings')),



      body: bookings.isEmpty



          ? const EmptyState(icon: Icons.confirmation_num_outlined, title: 'No bookings yet', message: 'Explore events and book your first ticket!')



          : ListView(padding: const EdgeInsets.all(16), children: [



              for (final booking in bookings)



                Card(color: Colors.white, child: ListTile(



                  leading: const CircleAvatar(backgroundColor: Color(0xFFE0F4E8), child: Icon(Icons.check_circle, color: Colors.green)),



                  title: Text(booking.event.title, style: const TextStyle(fontWeight: FontWeight.bold)),



                  subtitle: Text('${booking.event.date}\nSeats: ${booking.seats.join(', ')}\n${booking.quantity} ticket(s) • ₹${booking.total}\nBooking completed'),



                  isThreeLine: true,



                  trailing: IconButton(icon: const Icon(Icons.receipt_long, color: purple), tooltip: 'View ticket', onPressed: () => onViewTicket(booking)),



                )),



            ]),



    );



  }



}







class FavoritesScreen extends StatelessWidget {



  final List<Event> favoriteEvents;



  final Set<String> favoriteIds;



  final ValueChanged<Event> onFavorite;



  final ValueChanged<Event> onOpenEvent;



  const FavoritesScreen({super.key, required this.favoriteEvents, required this.favoriteIds, required this.onFavorite, required this.onOpenEvent});







  @override



  Widget build(BuildContext context) {



    return Scaffold(



      appBar: AppBar(title: const Text('Favourite Events')),



      body: favoriteEvents.isEmpty



          ? const EmptyState(icon: Icons.favorite_border, title: 'No favourites yet', message: 'Tap the heart on an event to save it here.')



          : ListView(padding: const EdgeInsets.all(16), children: [



              for (final event in favoriteEvents)



                EventCard(event: event, isFavorite: favoriteIds.contains(event.id), onFavorite: () => onFavorite(event), onTap: () => onOpenEvent(event)),



            ]),



    );



  }



}







class EmptyState extends StatelessWidget {



  final IconData icon;



  final String title;



  final String message;



  const EmptyState({super.key, required this.icon, required this.title, required this.message});







  @override



  Widget build(BuildContext context) => Center(child: Padding(



    padding: const EdgeInsets.all(30),



    child: Column(mainAxisSize: MainAxisSize.min, children: [



      Icon(icon, size: 70, color: Colors.grey),



      const SizedBox(height: 14),



      Text(title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),



      const SizedBox(height: 8),



      Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),



    ]),



  ));



}







class ProfileScreen extends StatefulWidget {



  const ProfileScreen({super.key});







  @override



  State<ProfileScreen> createState() => _ProfileScreenState();



}







class _ProfileScreenState extends State<ProfileScreen> {



  final nameController = TextEditingController(text: 'Guest User');



  final emailController = TextEditingController(text: 'guest@example.com');







  @override



  void dispose() {



    nameController.dispose();



    emailController.dispose();



    super.dispose();



  }







  void editProfile() {



    showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(



      title: const Text('Edit Demo Profile'),



      content: Column(mainAxisSize: MainAxisSize.min, children: [



        TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Name', prefixIcon: Icon(Icons.person))),



        TextField(controller: emailController, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.email))),



      ]),



      actions: [



        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),



        FilledButton(onPressed: () { setState(() {}); Navigator.pop(dialogContext); }, child: const Text('Save')),



      ],



    ));



  }







  @override



  Widget build(BuildContext context) => Scaffold(



    appBar: AppBar(title: const Text('My Profile')),



    body: ListView(padding: const EdgeInsets.all(24), children: [



      const SizedBox(height: 25),



      const CircleAvatar(radius: 48, child: Icon(Icons.person, size: 54)),



      const SizedBox(height: 16),



      Center(child: Text(nameController.text.isEmpty ? 'Guest User' : nameController.text, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold))),



      const SizedBox(height: 6),



      Center(child: Text(emailController.text, style: const TextStyle(color: Colors.grey))),



      const SizedBox(height: 26),



      Card(color: Colors.white, child: Column(children: [



        ListTile(leading: const Icon(Icons.edit_outlined, color: purple), title: const Text('Edit profile'), trailing: const Icon(Icons.chevron_right), onTap: editProfile),



        const Divider(height: 1),



        const ListTile(leading: Icon(Icons.info_outline, color: purple), title: Text('About this app'), subtitle: Text('Event Management App • Frontend demo')),



      ])),



      const SizedBox(height: 16),



      const Text('Your profile details are stored only while this app is running.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 12)),



    ]),



  );



}
