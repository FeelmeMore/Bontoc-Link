// ==============================
// Firebase Functions Entry Point
// ==============================

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';

admin.initializeApp();
const db = admin.firestore();

// ==============================
// Notify Client of Status Update
// ==============================
export const sendClientStatusUpdateNotification = functions.https.onCall(
  async (data, context) => {
    const { clientId, propertyTitle, status } = data;

    if (!clientId || !status) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Missing required data: clientId or status.'
      );
    }

    const allowedStatuses = ['cancelled', 'approved', 'rejected'];
    if (!allowedStatuses.includes(status)) {
      return {
        success: true,
        message: `Status '${status}' does not require a client push notification.`,
      };
    }

    const clientDoc = await db.collection('Users').doc(clientId).get();
    const clientToken = clientDoc.data()?.fcm_token;
    if (!clientToken) return { success: true, message: 'Client token not found.' };

    let title = 'Reservation Update';
    let body = `Your booking status for ${propertyTitle || 'a property'} is now ${status}.`;

    if (status === 'cancelled') {
      title = '❌ Reservation Cancelled';
      body = `The landlord has cancelled your booking for ${propertyTitle || 'their property'}.`;
    } else if (status === 'approved') {
      title = '✅ Booking Confirmed';
      body = `Great news! Your reservation for ${propertyTitle || 'their property'} has been approved.`;
    } else if (status === 'rejected') {
      title = '❌ Reservation Rejected';
      body = `Unfortunately, your booking for ${propertyTitle || 'their property'} has been rejected.`;
    }

    try {
      await admin.messaging().send({
        notification: { title, body },
        token: clientToken,
      });

      await db.collection('Notifications').add({
        userId: clientId,
        title,
        message: body,
        timestamp: admin.firestore.FieldValue.serverTimestamp(),
        read: false,
        type: `reservation_${status}`,
      });

      return { success: true };
    } catch (error) {
      console.error('Error sending client notification:', error);
      return { success: false, error: 'Failed to send client notification.' };
    }
  }
);

// ==============================
// Notify Landlord of New Reservation
// ==============================
export const sendReservationNotification = functions.https.onCall(
  async (data, context) => {
    const { landlordId, propertyTitle, clientName } = data;

    if (!landlordId || !propertyTitle || !clientName) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Missing required data: landlordId, propertyTitle, or clientName.'
      );
    }

    const landlordDoc = await db.collection('Users').doc(landlordId).get();
    const landlordToken = landlordDoc.data()?.fcm_token;
    if (!landlordToken) return { success: true, message: 'Landlord token not found.' };

    const title = '📌 New Reservation Request';
    const body = `${clientName} has made a reservation for ${propertyTitle}.`;

    try {
      await admin.messaging().send({
        notification: { title, body },
        token: landlordToken,
      });

      await db.collection('Notifications').add({
        userId: landlordId,
        title,
        message: body,
        timestamp: admin.firestore.FieldValue.serverTimestamp(),
        read: false,
        type: 'new_reservation',
      });

      return { success: true };
    } catch (error) {
      console.error('Error sending landlord notification:', error);
      return { success: false, error: 'Failed to send landlord notification.' };
    }
  }
);

// ==============================
// Notify Landlord if Client Cancels
// ==============================
export const sendLandlordCancellationNotification = functions.https.onCall(
  async (data, context) => {
    const { landlordId, propertyTitle } = data;
    if (!landlordId || !propertyTitle) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Missing landlordId or propertyTitle.'
      );
    }

    const landlordDoc = await db.collection('Users').doc(landlordId).get();
    const landlordToken = landlordDoc.data()?.fcm_token;
    if (!landlordToken) return { success: true, message: 'Landlord token not found.' };

    const title = '❌ Reservation Cancelled';
    const body = `A client cancelled the reservation for ${propertyTitle}.`;

    try {
      await admin.messaging().send({
        notification: { title, body },
        token: landlordToken,
      });

      await db.collection('Notifications').add({
        userId: landlordId,
        title,
        message: body,
        timestamp: admin.firestore.FieldValue.serverTimestamp(),
        read: false,
        type: 'client_cancel',
      });

      return { success: true };
    } catch (error) {
      console.error('Error sending landlord cancellation:', error);
      return { success: false, error: 'Failed to send landlord notification.' };
    }
  }
);
