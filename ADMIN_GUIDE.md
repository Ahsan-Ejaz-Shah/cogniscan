# Admin Guide - How to Login and Approve Psychiatrists

## Step 1: Create an Admin Account

**Note:** Admin accounts cannot be created through the app registration (for security reasons). You must create them manually through Firebase Console.

### Create Admin Account in Firebase Console
1. **Go to Firebase Console** → **Authentication** → **Users**
2. Click **"Add User"**
3. Enter your admin email and password
4. Click **"Add User"** - Note the **User UID** that is created
5. **Go to Firestore Database** → `users` collection
6. Click **"Add Document"** and use the **User UID** from step 4 as the document ID
7. Add the following fields:
   - `email`: (String) Your admin email
   - `fullName`: (String) Your name
   - `role`: (String) `"admin"` (must be exactly "admin")
   - `isActive`: (Boolean) `true`
   - `isApproved`: (Boolean) `true`
   - `createdAt`: (Timestamp) Current timestamp
8. Click **"Save"**

**Example Firestore Document:**
```json
{
  "email": "admin@cogniscan.com",
  "fullName": "Admin User",
  "role": "admin",
  "isActive": true,
  "isApproved": true,
  "createdAt": [Firestore Timestamp]
}
```

## Step 2: Login as Admin

1. Open the app
2. Enter your **admin email** and **password**
3. Click **Login**
4. You'll be automatically redirected to the **Admin Dashboard**

## Step 3: Approve Psychiatrists

Once logged in as admin, you'll see the Admin Dashboard with:

### Pending Approvals Section
- Shows all psychiatrists waiting for approval
- Displays their name, email, specialization, and request date
- Shows a badge with the count of pending approvals

### To Approve a Psychiatrist:
1. Scroll to the **"Pending Approvals"** section
2. Find the psychiatrist you want to approve
3. Click the **"Approve"** button (green button)
4. Confirm the approval in the dialog
5. The psychiatrist will be approved and can now use the app

### To Reject a Psychiatrist:
1. Find the psychiatrist in the pending approvals list
2. Click the **"Reject"** button (red outlined button)
3. Confirm the rejection in the dialog
4. The psychiatrist's account will be deactivated

## Admin Dashboard Features

### Statistics
- **Total Users**: Shows total number of users in the system
- **Students**: Count of student accounts
- **Parents**: Count of parent accounts
- **Psychiatrists**: Count of approved psychiatrists

### Pending Approvals
- Real-time list of psychiatrists waiting for approval
- Shows request date (e.g., "2 hours ago", "5 days ago")
- Approve/Reject buttons for each request

### Quick Actions
- Manage Exercises (coming soon)
- View Reports (coming soon)
- Manage Tests (coming soon)

## Notes

- **Admin accounts are automatically approved** (no approval needed)
- **Psychiatrist accounts require admin approval** before they can fully use the app
- The dashboard updates in real-time as psychiatrists register
- Rejected psychiatrists have their accounts deactivated but can be reactivated later if needed

## Troubleshooting

**Q: Why can't I see Admin role in registration?**
A: Admin accounts are not available through app registration for security reasons. You must create them manually in Firebase Console as described above.

**Q: I created an admin account but can't login?**
A: 
1. Verify the account exists in Firebase Authentication
2. Check that the Firestore document exists in the `users` collection with the correct User UID
3. Ensure the `role` field is exactly `"admin"` (lowercase, in quotes)
4. Make sure `isActive` is set to `true`
5. Try logging in with the email and password you created

**Q: Pending approvals not showing?**
A: Make sure there are psychiatrists registered with `isApproved: false` in Firestore. Check the Firestore console to verify.

