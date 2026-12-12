// Keys of the dictionary the widget hands to the app through System.exitTo().
// Shared so both ends cannot drift apart.
const HANDOVER_AT = "at";
const HANDOVER_ACC = "acc";
const HANDOVER_ON = "on";

// One key, not four: storage writes to flash, and this sits on the button path.
const STORAGE_KEY_RUN = "run";
