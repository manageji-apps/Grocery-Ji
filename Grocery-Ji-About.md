![Grocery Ji logo](Grocery-Ji-logo.png)

# Grocery Ji

**Grocery Store Management System**

A simple system for a grocery store: items sold by weight or piece, credit customers, suppliers and daily accounts.

Grocery Ji runs on **Android phones** and **Windows PCs**, keeps working **without internet**, and shares your organisation's data safely between everyone who uses it.

---

## Who is it for?

Everyone in your organisation gets a role, and sees only what that role needs.

| Role | What they can do |
|---|---|
| **Organisation Admin** | Everything: all records, users, settings and reports. |
| **Owner** | All data, prices, purchases, accounts and reports. |
| **Cashier** | Billing, credit (khata) and payments. |
| **Helper** | Stock movements. |
| **Viewer / Auditor** | Read-only: every record and the reports; cannot change anything. |

---

## What you can manage

Grocery Ji has 9 main areas:

- **Items**
- **Stock movements**
- **Credit customers (khata)**
- **Khata entries**
- **Sales and billing**
- **Suppliers**
- **Purchases and payables**
- **Daily accounts**
- **Day closing**

### Items

**You record:** Name, Code, Category, Unit, Price, Tax %, Stock, Reorder level, Expiry, Local name.
- **Unit:** Piece / Kg / Litre / Pack / Box / Metre
- **Colour-coded rows:** light red when overdue or expired, orange when due soon, green when fine.
- **Shows what belongs to it:** stock movements, on the same screen.

### Stock movements

**You record:** Item, Move date, Kind, Qty, Batch, Note.
- **Kind:** Purchase / Sale / Return in / Return out / Damage / Count gain / Count loss
- **Linked to:** item, so you pick them from a list instead of retyping.

### Credit customers (khata)

**You record:** Name, Mobile, Balance.
- **Colour-coded rows:** light red when overdue or expired, orange when due soon, green when fine.
- **Shows what belongs to it:** khata entries, on the same screen.

### Khata entries

**You record:** Credit customer, Entry date, Kind, Amount, Note.
- **Kind:** Credit given / Payment
- **Linked to:** credit customer, so you pick them from a list instead of retyping.

### Sales and billing

**You record:** Sale date, Credit customer, Items, Amount, Discount, Tax %, Total, Paid, Balance, Mode, Status.
- **Mode:** Cash / UPI / Card / Bank transfer / Cheque / Other
- **Status:** Completed / Held / Returned
- **Linked to:** credit customer, so you pick them from a list instead of retyping.
- **Numbered automatically:** GRB-yyyy-nnn.
- **Colour-coded rows:** light red when overdue or expired, orange when due soon, green when fine.

### Suppliers

**You record:** Name, Mobile, Address, GSTIN.

### Purchases and payables

**You record:** Supplier, Pur date, Invoice no, Amount, Paid, Balance, Status.
- **Status:** Unpaid / Part paid / Paid
- **Linked to:** supplier, so you pick them from a list instead of retyping.
- **Numbered automatically:** PUR-yyyy-nnn.
- **Colour-coded rows:** light red when overdue or expired, orange when due soon, green when fine.

### Daily accounts

**You record:** Exp date, Head, Amount, Note.

### Day closing

**You record:** Close date, Opening, Sales, Expenses, Expected, Counted, Difference, Note.
- **Colour-coded rows:** light red when overdue or expired, orange when due soon, green when fine.

### Smart behaviour

- Totals, balances and stock levels update by themselves from the records beneath them.

---

## Alerts that tell you what needs attention

Rows are colour-coded, and an alerts screen lists everything that needs attention. It is worked out on your own device, so it works offline too.

- 🔴 **Light red**: Expired / out of stock. Expiry passed or zero stock.
- 🟠 **Orange**: Expiring soon / low. Within the alert period or at the minimum.
- 🟢 **Green**: Fresh / available. Valid and in stock.

---

## Dashboard, search and reports

- **Dashboard:** the figures that matter at a glance, items that need attention, and shortcuts to every area.
- **Search:** one search box across everything you are allowed to see.
- **18 ready-made reports:**

  - Items
  - Overdue items
  - Stock movements
  - Credit customers (khata)
  - Overdue credit customers (khata)
  - Khata entries
  - Khata entries by kind
  - Sales and billing
  - Sales and billing by status
  - Sales and billing by mode
  - Overdue sales and billing
  - Suppliers
  - Purchases and payables
  - Purchases and payables by status
  - Purchases and payables by supplier
  - Overdue purchases and payables
  - Daily accounts
  - Daily accounts by head

  Choose a report and a period, view it on screen, or download it as **Excel, PDF or CSV**.

---

## Who can see and change what

*Edit* means the role can add and change records; *View* means read-only.

| Module | Organisation Admin | Owner | Cashier | Helper | Viewer / Auditor |
|---|---|---|---|---|---|
| Items | Edit | Edit | View | Edit | View |
| Stock movements | Edit | Edit | Edit | Edit | View |
| Credit customers (khata) | Edit | Edit | Edit | View | View |
| Khata entries | Edit | Edit | Edit | View | View |
| Sales and billing | Edit | Edit | Edit | View | View |
| Suppliers | Edit | Edit | View | View | View |
| Purchases and payables | Edit | Edit | View | View | View |
| Daily accounts | Edit | Edit | Edit | View | View |
| Day closing | Edit | Edit | View | View | View |

People can be assigned to specific branches, and then see only the records of the branches they belong to. This is checked on the device **and again** in the organisation's shared sheet, so hiding a screen is never the only protection.

---

## Works without internet

Every phone and PC keeps its own copy of your data. You can add and change records anywhere, with or without a connection. When the internet is available, the app shares changes with your organisation's **own Google Sheet**, which holds the shared copy. There is no other server and no subscription server to depend on.

If two people change the same record at the same time, the app shows both versions **side by side** and lets you choose which to keep. Nothing is overwritten silently.

---

## Signing in (no passwords to remember)

1. **The administrator sets up the organisation once.** Choose *I am the admin*, enter your mobile number, name and organisation name, and connect the organisation's own Google Sheet by pasting a small script (an in-app guide walks you through it, with a *Copy script* button). The organisation is created and an **invite code** is shown.
2. **Each team member asks for access.** Choose *I am a user*, enter your mobile number, name and the invite code, and tap *Request access*.
3. **The administrator approves** the request under *Users & roles* and gives the person one or more roles.
4. From then on the app **opens straight in**. Each approved device keeps its own secret key; the shared sheet stores only a fingerprint of it.

The administrator can approve or reject requests, change roles, disable a person who has left, sign everyone out of every device, and recover the organisation on a new phone or PC with the admin key.

---

## Backup, history and your data

- **Password-protected backups:** create an encrypted backup of everything on your device, store it wherever you like, and check that it can be restored.
- **Change history:** an audit log records who changed what, and when.
- **Your own logo and organisation name:** the administrator can set them in the app.
- **Your data is yours:** it lives on your devices and in your own Google Sheet.

---

## Where things stand today

The **Android app** and the **Windows app** are both built (27 Nov 2026) and have passed our automated checks of the screens, forms, reports and business rules, and of the permission rules in the shared sheet.

**What this means for you**

- The Android app is a ready-to-install file and the Windows app is a ready-to-run folder. Neither is in the Google Play Store or the Microsoft Store yet.
- We have not yet tried them on real devices in the field. If you would like to pilot it with your team, contact us.

**Not included yet**

- Push notifications
- Photo / file upload (links only)
- Configurable alert periods
- Print layouts

---

## Frequently asked questions

**Do we need internet to use Grocery Ji?**  
No. Everything works offline. Internet is only needed to share changes between devices.

**Where is our data stored?**  
On each device, and in a Google Sheet that belongs to your organisation. We do not keep your data on our servers.

**Can several people use it at once?**  
Yes. Each person is approved by the administrator and given a role. Changes are shared when devices connect.

**What if someone leaves the organisation?**  
The administrator disables the account, and can sign that person out of every device.

**We have more than one branch. Can each see its own records?**  
Yes. Assign people to a branch and they see only that branch's records.

**Can I take my data out?**  
Yes. Every report can be downloaded as Excel, PDF or CSV, and encrypted backups can be created at any time.

**Is there an iPhone version?**  
Not yet. Today there are Android and Windows apps.
