const { onDocumentCreated } = require('firebase-functions/v2/firestore');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');

initializeApp();

exports.notifyVendorOnBooking = onDocumentCreated(
  'bookings/{bookingId}',
  async (event) => {
    const snap = event.data;
    if (!snap) return;

    const booking = snap.data() || {};
    const venueId = booking.venueId;
    if (!venueId) return;

    const db = getFirestore();
    const tokensSnap = await db.collection('vendorTokens').get();
    if (tokensSnap.empty) return;

    const tokens = tokensSnap.docs
      .map((doc) => doc.data().token || doc.id)
      .filter(Boolean);
    if (tokens.length === 0) return;

    let venueName = 'your venue';
    const venueDoc = await db.collection('venues').doc(venueId).get();
    if (venueDoc.exists && venueDoc.data().name) {
      venueName = venueDoc.data().name;
    }

    const seatsBooked = booking.seatsBooked || 1;
    const seatWord = seatsBooked === 1 ? 'seat' : 'seats';

    const response = await getMessaging().sendEachForMulticast({
      tokens,
      notification: {
        title: 'New Booking',
        body: `${seatsBooked} ${seatWord} booked at ${venueName}.`,
      },
      data: {
        venueId: String(venueId),
        bookingId: String(event.params.bookingId),
      },
      android: {
        notification: {
          channelId: 'vendor_bookings',
        },
      },
    });

    // Remove stale/unregistered tokens from Firestore.
    const deletions = [];
    response.responses.forEach((res, index) => {
      if (!res.success && res.error) {
        const code = res.error.code;
        if (
          code === 'messaging/registration-token-not-registered' ||
          code === 'messaging/invalid-registration-token'
        ) {
          deletions.push(
            db.collection('vendorTokens').doc(tokens[index]).delete(),
          );
        }
      }
    });

    if (deletions.length > 0) {
      await Promise.all(deletions);
    }
  },
);
