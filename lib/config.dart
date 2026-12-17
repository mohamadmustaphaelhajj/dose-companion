/// Backend address and publishable key. Both are public by design: they are
/// shipped inside every copy of the app, and row-level security decides what
/// each signed-in phone can read or write (tested in supabase/tests/).
/// Never put a secret or service-role key here.
const supabaseUrl = 'https://gqeussfeojezrcvbsuoi.supabase.co';
const supabasePublishableKey = 'sb_publishable_X5OMqx18xMvTOJaE6Xghiw_kRfw1ZZd';
