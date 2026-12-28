-- =============================================================================
-- Madden NFL Mobile (2015-2016 Era Clone) - PostgreSQL / Supabase Schema
-- =============================================================================
-- Access model:
--   * Supabase Postgres with Row Level Security (RLS) enabled on every table.
--   * Direct client reads via authenticated Supabase JWT; all economy, pack,
--     lineup, set, auction, H2H, season, and league state mutations go through
--     Next.js API Route Handlers (Service Role / transactional SQL RPCs) to
--     guarantee server-authoritative validation, stamina math, and atomicity.
-- =============================================================================

create extension if not exists pgcrypto;
create extension if not exists pg_trgm;

-- Shared trigger function to maintain updated_at in UTC
create or replace function set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- -----------------------------------------------------------------------------
-- 1. Reference Catalogs (Public Read, Admin/Seed Write)
-- -----------------------------------------------------------------------------

create table team_identities (
  id uuid primary key default gen_random_uuid(),
  city text not null,
  name text not null,
  abbr text not null unique,
  conference text not null check (conference in ('AFC', 'NFC')),
  division text not null check (division in ('North', 'South', 'East', 'West')),
  primary_color text not null,
  secondary_color text not null,
  logo_asset_key text not null default '',
  helmet_asset_key text not null default '',
  stadium_name text not null,
  playbook_style text not null default 'balanced',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index idx_team_identities_conf_div on team_identities (conference, division);

create table player_templates (
  id uuid primary key default gen_random_uuid(),
  first_name text not null,
  last_name text not null,
  full_name text generated always as (first_name || ' ' || last_name) stored,
  team_id uuid not null references team_identities(id) on delete restrict,
  position text not null check (position in (
    'QB', 'HB', 'FB', 'WR', 'TE', 'OT', 'OG', 'C',
    'DE', 'DT', 'OLB', 'MLB', 'CB', 'S', 'K', 'P', 'KR', 'PR'
  )),
  program_name text not null default 'Base',
  era text not null default 'current_2026' check (era in ('current_2026', 'classic_2015', 'retro_legend', 'themed_program')),
  jersey_number integer not null default 0 check (jersey_number between 0 and 99),
  tier text not null check (tier in ('bronze', 'silver', 'gold', 'elite', 'master')),
  base_ovr integer not null check (base_ovr between 40 and 99),
  is_auctionable boolean not null default true,
  quicksell_coins bigint not null default 100 check (quicksell_coins >= 0),
  boost_stat text,
  boost_amount integer not null default 0,
  boost_scope text check (boost_scope in ('none', 'self', 'position', 'team')) not null default 'none',
  art_variant text not null default 'base',
  portrait_asset_key text not null default '',
  headshot_url text,
  -- 28 MM15/MM16 attributes: spd, str, agi, acc, awr, cat, cit, rte, thp, tha,
  -- tas, tam, tad, trk, elu, bcv, pbk, rbk, tak, htp, pwm, fnm, bsh, mcv, zcv, prs, kpw, kac
  stats jsonb not null default '{}',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index idx_player_templates_team on player_templates (team_id);
create index idx_player_templates_filter on player_templates (position, tier, base_ovr desc);
create index idx_player_templates_full_name_trgm on player_templates using gin (full_name gin_trgm_ops);

create table collectible_templates (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text not null default '',
  banner_art_key text not null default 'default_set',
  category text not null check (category in ('trophy', 'promo', 'domination', 'master', 'quicksell', 'h2h_collectible', 'season_collectible')),
  tier text not null check (tier in ('bronze', 'silver', 'gold', 'elite', 'special')),
  program_name text not null default 'Core',
  is_auctionable boolean not null default false,
  quicksell_coins bigint not null default 50 check (quicksell_coins >= 0),
  art_key text not null default 'default',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index idx_collectible_templates_cat_tier on collectible_templates (category, tier);
create index idx_collectible_templates_title_trgm on collectible_templates using gin (title gin_trgm_ops);

create table pack_definitions (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  title text not null,
  description text not null default '',
  banner_art_key text not null default 'default_set',
  category text not null check (category in ('featured', 'packs', 'bundles', 'reward', 'starter')),
  ribbon_tag text,
  banner_art_key text not null default 'pro_pack',
  cost_coins bigint check (cost_coins is null or cost_coins >= 0),
  cost_cash integer check (cost_cash is null or cost_cash >= 0),
  -- JSON array of slot specs: [{kind:'player'|'collectible', min_tier, max_tier, count, weights}]
  item_slots jsonb not null,
  limit_per_user integer check (limit_per_user is null or limit_per_user > 0),
  is_active boolean not null default true,
  expires_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index idx_pack_definitions_active on pack_definitions (is_active, category, expires_at);

create table play_definitions (
  id uuid primary key default gen_random_uuid(),
  unit text not null check (unit in ('offense', 'defense', 'special_teams')),
  formation text not null,
  name text not null,
  category text not null check (category in ('run', 'short_pass', 'long_pass', 'pa', 'zone', 'man', 'blitz', 'st')),
  is_counterable boolean not null default true,
  -- Route waypoints, blocking assignments, defensive zones/blitz lanes
  routes_and_assignments jsonb not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (unit, formation, name)
);
create index idx_play_definitions_unit_cat on play_definitions (unit, category);

-- -----------------------------------------------------------------------------
-- 2. User Profiles & Progression
-- -----------------------------------------------------------------------------

create table user_profiles (
  id uuid primary key default gen_random_uuid(),
  auth_user_id uuid unique references auth.users(id) on delete cascade,
  uid_display text not null unique,
  display_name text not null,
  avatar_team_id uuid references team_identities(id) on delete set null,
  onboarding_step text not null default 'enter_name'
    check (onboarding_step in ('enter_name', 'pick_team', 'starter_pack', 'intro_drill', 'complete')),
  level integer not null default 1 check (level between 1 and 50),
  xp bigint not null default 0 check (xp >= 0),
  stamina_current integer not null default 20 check (stamina_current >= 0),
  stamina_max integer not null default 20 check (stamina_max >= 20),
  stamina_updated_at timestamptz not null default now(),
  coins bigint not null default 0 check (coins >= 0),
  madden_cash integer not null default 200 check (madden_cash >= 0),
  fans_total bigint not null default 0 check (fans_total >= 0),
  h2h_division text not null default 'Rookie III' check (h2h_division in (
    'Rookie III', 'Rookie II', 'Rookie I',
    'Pro III', 'Pro II', 'Pro I',
    'All-Pro III', 'All-Pro II', 'All-Pro I',
    'All-Madden III', 'All-Madden II', 'All-Madden I',
    'Hall of Fame'
  )),
  team_ovr integer not null default 55 check (team_ovr between 40 and 105),
  offense_ovr integer not null default 55 check (offense_ovr between 40 and 105),
  defense_ovr integer not null default 55 check (defense_ovr between 40 and 105),
  special_ovr integer not null default 55 check (special_ovr between 40 and 105),
  linked_providers text[] not null default array['guest']::text[],
  control_prefs jsonb not null default '{"skillInput":"button","autoSprint":true,"cameraAngle":"wide","sfxVolume":0.8,"crowdVolume":0.6}'::jsonb,
  is_bot boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index idx_user_profiles_avatar_team on user_profiles (avatar_team_id);
create index idx_user_profiles_h2h_matchmaking on user_profiles (h2h_division, fans_total, team_ovr) where is_bot = false;
create index idx_user_profiles_bots on user_profiles (is_bot, team_ovr) where is_bot = true;

-- -----------------------------------------------------------------------------
-- 3. Inventory, 30-Slot Lineup & Boosts
-- -----------------------------------------------------------------------------

create table player_instances (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references user_profiles(id) on delete cascade,
  template_id uuid not null references player_templates(id) on delete restrict,
  acquired_at timestamptz not null default now(),
  status text not null default 'bench'
    check (status in ('roster', 'bench', 'auction', 'set_locked', 'quicksold')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index idx_player_instances_user_status on player_instances (user_id, status);
create index idx_player_instances_template on player_instances (template_id);

create table lineup_slots (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references user_profiles(id) on delete cascade,
  slot_key text not null check (slot_key in (
    -- Offense (12)
    'QB', 'HB', 'FB_FLEX', 'WR1', 'WR2', 'TE', 'WR_TE_FLEX', 'OT1', 'OT2', 'OG1', 'OG2', 'C',
    -- Defense (14)
    'DE1', 'DE2', 'DT1', 'DT2', 'OLB1', 'OLB2', 'MLB1', 'MLB_FLEX', 'CB1', 'CB2', 'NICKEL', 'DIME', 'FS', 'SS',
    -- Special Teams (4)
    'K', 'P', 'KR', 'PR'
  )),
  unit text not null check (unit in ('offense', 'defense', 'special_teams')),
  player_instance_id uuid not null references player_instances(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, slot_key),
  unique (player_instance_id)
);
create index idx_lineup_slots_user on lineup_slots (user_id, unit);

create table collectible_items (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references user_profiles(id) on delete cascade,
  template_id uuid not null references collectible_templates(id) on delete restrict,
  quantity integer not null default 1 check (quantity >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, template_id)
);
create index idx_collectible_items_user on collectible_items (user_id) where quantity > 0;
create index idx_collectible_items_template on collectible_items (template_id);

-- -----------------------------------------------------------------------------
-- 4. Packs, Sets & Inbox
-- -----------------------------------------------------------------------------

create table pack_openings (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references user_profiles(id) on delete cascade,
  pack_definition_id uuid not null references pack_definitions(id) on delete restrict,
  idempotency_key text not null,
  currency_used text not null check (currency_used in ('coins', 'madden_cash', 'reward', 'free')),
  amount_paid bigint not null default 0 check (amount_paid >= 0),
  revealed_items jsonb not null default '[]',
  status text not null default 'pending_reveal' check (status in ('pending_reveal', 'revealed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, idempotency_key)
);
create index idx_pack_openings_user on pack_openings (user_id, created_at desc);

create table set_definitions (
  id uuid primary key default gen_random_uuid(),
  category text not null check (category in ('upgrades', 'team_sets', 'legends', 'live_events', 'seasonal', 'mobile_master')),
  title text not null,
  description text not null default '',
  banner_art_key text not null default 'default_set',
  -- Array of slot specs: [{slot_index, label, kind:'player'|'collectible', tier, category, template_id}]
  requirements jsonb not null,
  reward_pack_id uuid references pack_definitions(id) on delete restrict,
  reward_player_template_id uuid references player_templates(id) on delete restrict,
  reward_coins bigint not null default 0 check (reward_coins >= 0),
  is_repeatable boolean not null default true,
  cooldown_seconds integer not null default 0 check (cooldown_seconds >= 0),
  expires_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint chk_set_has_reward check (
    reward_pack_id is not null or reward_player_template_id is not null or reward_coins > 0
  )
);
create index idx_set_definitions_cat_exp on set_definitions (category, expires_at);

create table set_progress (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references user_profiles(id) on delete cascade,
  set_id uuid not null references set_definitions(id) on delete cascade,
  -- Map of slot_index -> {kind, player_instance_id | collectible_template_id}
  slotted_items jsonb not null default '{}',
  completions_count integer not null default 0 check (completions_count >= 0),
  last_completed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, set_id)
);
create index idx_set_progress_user on set_progress (user_id);
create index idx_set_progress_set on set_progress (set_id);

create table inbox_items (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references user_profiles(id) on delete cascade,
  item_type text not null check (item_type in ('pack', 'coins', 'madden_cash', 'player', 'collectible', 'news')),
  title text not null,
  body text not null default '',
  payload jsonb not null default '{}',
  is_read boolean not null default false,
  claimed_at timestamptz,
  expires_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index idx_inbox_items_user_unclaimed on inbox_items (user_id, claimed_at, created_at desc);

-- -----------------------------------------------------------------------------
-- 5. Live Events
-- -----------------------------------------------------------------------------

create table live_events (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text not null default '',
  banner_art_key text not null default 'default_set',
  program_name text not null default 'Daily Warmup',
  map_x numeric(5,2) not null check (map_x between 0 and 100),
  map_y numeric(5,2) not null check (map_y between 0 and 100),
  stamina_cost integer not null check (stamina_cost >= 0),
  min_level integer not null default 1 check (min_level >= 1),
  star_rating numeric(2,1) not null default 2.5,
  is_repeatable boolean not null default true,
  banner_art_key text not null default 'default_event',
  challenge_type text not null check (challenge_type in (
    'passing_drill', 'rushing_drill', 'oklahoma', 'comeback', 'full_quarter', 'fg_drill'
  )),
  difficulty text not null check (difficulty in ('rookie', 'pro', 'all_pro', 'all_madden')),
  cpu_team_id uuid references team_identities(id) on delete set null,
  drill_config jsonb not null default '{}',
  first_win_pack_id uuid references pack_definitions(id) on delete restrict,
  repeat_pack_id uuid references pack_definitions(id) on delete restrict,
  first_win_coins bigint not null default 500 check (first_win_coins >= 0),
  repeat_coins bigint not null default 150 check (repeat_coins >= 0),
  xp_reward integer not null default 50 check (xp_reward >= 0),
  is_tutorial boolean not null default false,
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint chk_live_event_window check (ends_at > starts_at)
);
create index idx_live_events_window on live_events (starts_at, ends_at);
create index idx_live_events_program on live_events (program_name);

create table live_event_completions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references user_profiles(id) on delete cascade,
  live_event_id uuid not null references live_events(id) on delete cascade,
  wins_count integer not null default 0 check (wins_count >= 0),
  first_win_claimed boolean not null default false,
  last_played_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, live_event_id)
);
create index idx_live_event_comp_user on live_event_completions (user_id);

-- -----------------------------------------------------------------------------
-- 6. Auction House
-- -----------------------------------------------------------------------------

create table auction_listings (
  id uuid primary key default gen_random_uuid(),
  seller_id uuid not null references user_profiles(id) on delete cascade,
  item_type text not null check (item_type in ('player', 'collectible')),
  player_instance_id uuid references player_instances(id) on delete cascade,
  collectible_template_id uuid references collectible_templates(id) on delete restrict,
  -- Denormalized search snapshot for fast multi-facet filtering
  item_name text not null,
  item_tier text not null,
  item_position text,
  item_team_id uuid references team_identities(id) on delete set null,
  item_ovr integer,
  start_price bigint not null check (start_price >= 100),
  current_bid bigint check (current_bid is null or current_bid >= start_price),
  buy_now_price bigint check (buy_now_price is null or buy_now_price > start_price),
  highest_bidder_id uuid references user_profiles(id) on delete set null,
  duration_hours integer not null check (duration_hours in (4, 8, 12, 24)),
  expires_at timestamptz not null,
  status text not null default 'active' check (status in ('active', 'sold', 'expired', 'seller_claimed')),
  tax_rate numeric(4,2) not null default 0.10 check (tax_rate between 0 and 0.50),
  winner_claimed boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint chk_ah_item_xor check (
    (item_type = 'player' and player_instance_id is not null and collectible_template_id is null) or
    (item_type = 'collectible' and collectible_template_id is not null and player_instance_id is null)
  ),
  constraint chk_ah_expiry check (expires_at > created_at)
);
create unique index idx_ah_one_active_player on auction_listings (player_instance_id) where status = 'active' and player_instance_id is not null;
create index idx_ah_active_search on auction_listings (status, expires_at, item_tier, item_position, item_ovr desc, buy_now_price) where status = 'active';
create index idx_ah_name_trgm on auction_listings using gin (item_name gin_trgm_ops);
create index idx_ah_seller on auction_listings (seller_id, status, expires_at);
create index idx_ah_bidder on auction_listings (highest_bidder_id, status);

create table auction_bids (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references auction_listings(id) on delete cascade,
  bidder_id uuid not null references user_profiles(id) on delete cascade,
  amount bigint not null check (amount >= 100),
  is_buy_now boolean not null default false,
  refunded_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index idx_auction_bids_listing on auction_bids (listing_id, amount desc);
create index idx_auction_bids_bidder on auction_bids (bidder_id, created_at desc);

-- -----------------------------------------------------------------------------
-- 7. Head-to-Head (H2H) & Gameplan Counters
-- -----------------------------------------------------------------------------

create table gameplan_slots (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references user_profiles(id) on delete cascade,
  slot_index integer not null check (slot_index between 1 and 5),
  play_id uuid not null references play_definitions(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, slot_index),
  unique (user_id, play_id)
);
create index idx_gameplan_slots_user on gameplan_slots (user_id);

create table h2h_matches (
  id uuid primary key default gen_random_uuid(),
  player_a_id uuid not null references user_profiles(id) on delete cascade,
  player_b_id uuid not null references user_profiles(id) on delete cascade,
  division_at_start text not null,
  fan_stakes bigint not null default 1000 check (fan_stakes > 0),
  score_a integer not null default 0 check (score_a >= 0),
  score_b integer not null default 0 check (score_b >= 0),
  current_turn_user_id uuid references user_profiles(id) on delete set null,
  drive_number integer not null default 1 check (drive_number between 1 and 6),
  status text not null default 'active' check (status in ('active', 'completed', 'expired', 'forfeited')),
  winner_user_id uuid references user_profiles(id) on delete set null,
  turn_expires_at timestamptz not null default (now() + interval '48 hours'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint chk_h2h_distinct_players check (player_a_id <> player_b_id)
);
create index idx_h2h_matches_player_a on h2h_matches (player_a_id, status, updated_at desc);
create index idx_h2h_matches_player_b on h2h_matches (player_b_id, status, updated_at desc);
create index idx_h2h_matches_expiry on h2h_matches (status, turn_expires_at) where status = 'active';

-- -----------------------------------------------------------------------------
-- 8. Seasons Mode (16 Games + Playoffs + Super Bowl)
-- -----------------------------------------------------------------------------

create table season_campaigns (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references user_profiles(id) on delete cascade,
  season_number integer not null check (season_number >= 1),
  user_team_id uuid not null references team_identities(id) on delete restrict,
  current_week integer not null default 1 check (current_week between 1 and 20),
  wins integer not null default 0 check (wins >= 0),
  losses integer not null default 0 check (losses >= 0),
  passing_yards integer not null default 0 check (passing_yards >= 0),
  rushing_yards integer not null default 0 check (rushing_yards >= 0),
  status text not null default 'regular' check (status in ('regular', 'playoffs', 'super_bowl', 'completed', 'eliminated')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, season_number)
);
create index idx_season_campaigns_user on season_campaigns (user_id, season_number desc);

create table season_games (
  id uuid primary key default gen_random_uuid(),
  campaign_id uuid not null references season_campaigns(id) on delete cascade,
  week_number integer not null check (week_number between 1 and 20),
  round_label text not null default 'Regular Season',
  opponent_team_id uuid not null references team_identities(id) on delete restrict,
  is_home boolean not null default true,
  user_score integer not null default 0 check (user_score >= 0),
  cpu_score integer not null default 0 check (cpu_score >= 0),
  quarter integer not null default 1 check (quarter between 1 and 5),
  clock_seconds integer not null default 90 check (clock_seconds >= 0),
  ball_yardline integer not null default 20 check (ball_yardline between 1 and 99),
  down integer not null default 1 check (down between 1 and 4),
  yards_to_go integer not null default 10 check (yards_to_go >= 1),
  possession text not null default 'user' check (possession in ('user', 'cpu')),
  -- Mid-game Save & Exit box score & play-by-play film
  game_state_json jsonb not null default '{}',
  status text not null default 'pending' check (status in ('pending', 'in_progress', 'final')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (campaign_id, week_number)
);
create index idx_season_games_campaign on season_games (campaign_id, week_number);

-- -----------------------------------------------------------------------------
-- 9. Leagues, Chat, LvL Tournaments & Drive Film
-- -----------------------------------------------------------------------------

create table leagues (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  description text not null default '',
  badge_id text not null default 'shield_01',
  min_ovr integer not null default 60 check (min_ovr between 40 and 105),
  min_fans bigint not null default 0 check (min_fans >= 0),
  is_open boolean not null default true,
  total_fans bigint not null default 0 check (total_fans >= 0),
  commissioner_id uuid references user_profiles(id) on delete set null,
  is_bot_league boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index idx_leagues_search on leagues (is_open, total_fans desc);

create table league_members (
  id uuid primary key default gen_random_uuid(),
  league_id uuid not null references leagues(id) on delete cascade,
  user_id uuid not null references user_profiles(id) on delete cascade,
  role text not null default 'member' check (role in ('commissioner', 'admin', 'member')),
  joined_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id)
);
create index idx_league_members_league on league_members (league_id, role);

create table league_chat_messages (
  id uuid primary key default gen_random_uuid(),
  league_id uuid not null references leagues(id) on delete cascade,
  sender_id uuid references user_profiles(id) on delete set null,
  message_type text not null default 'chat' check (message_type in ('chat', 'system', 'drive_share')),
  body text not null check (char_length(body) between 1 and 500),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index idx_league_chat_league_time on league_chat_messages (league_id, created_at desc);

create table league_tournaments (
  id uuid primary key default gen_random_uuid(),
  tournament_type text not null default 'lvl' check (tournament_type in ('lvl', 'championship')),
  league_a_id uuid not null references leagues(id) on delete cascade,
  league_b_id uuid references leagues(id) on delete cascade,
  status text not null default 'active' check (status in ('searching', 'active', 'finished')),
  score_a integer not null default 0 check (score_a >= 0),
  score_b integer not null default 0 check (score_b >= 0),
  bracket_state jsonb not null default '{}',
  started_at timestamptz not null default now(),
  ends_at timestamptz not null default (now() + interval '24 hours'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index idx_league_tournaments_leagues on league_tournaments (league_a_id, league_b_id, status);
create index idx_league_tournaments_ends on league_tournaments (status, ends_at) where status = 'active';

create table drive_records (
  id uuid primary key default gen_random_uuid(),
  mode text not null check (mode in ('h2h', 'lvl', 'championship')),
  h2h_match_id uuid references h2h_matches(id) on delete cascade,
  tournament_id uuid references league_tournaments(id) on delete cascade,
  offense_user_id uuid not null references user_profiles(id) on delete cascade,
  defense_user_id uuid not null references user_profiles(id) on delete cascade,
  drive_index integer not null check (drive_index between 1 and 6),
  -- Array of {play_id, play_name, yards, was_countered, result, clock_remaining}
  plays jsonb not null default '[]',
  points_scored integer not null default 0 check (points_scored in (0, 2, 3, 6, 7, 8)),
  passing_yards integer not null default 0,
  rushing_yards integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint chk_drive_parent check (
    (mode = 'h2h' and h2h_match_id is not null and tournament_id is null) or
    (mode in ('lvl', 'championship') and tournament_id is not null and h2h_match_id is null)
  )
);
create unique index idx_drive_h2h_unique on drive_records (h2h_match_id, drive_index) where h2h_match_id is not null;
create index idx_drive_tournament on drive_records (tournament_id, offense_user_id, defense_user_id);

create table league_achievements (
  id uuid primary key default gen_random_uuid(),
  league_id uuid not null references leagues(id) on delete cascade,
  metric text not null check (metric in ('passing_yards', 'rushing_yards', 'season_wins')),
  tier integer not null default 1 check (tier between 1 and 10),
  progress_value bigint not null default 0 check (progress_value >= 0),
  target_value bigint not null check (target_value > 0),
  reward_player_template_id uuid references player_templates(id) on delete restrict,
  unlocked_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (league_id, metric)
);
create index idx_league_achievements_league on league_achievements (league_id);

-- -----------------------------------------------------------------------------
-- 10. Trophy Room & Daily / Mobile Master Achievements
-- -----------------------------------------------------------------------------

create table achievement_definitions (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  category text not null check (category in ('daily', 'gameplay', 'h2h', 'seasons', 'leagues', 'master')),
  title text not null,
  description text not null,
  metric_key text not null,
  target_value bigint not null check (target_value > 0),
  reward_coins bigint not null default 0 check (reward_coins >= 0),
  reward_cash integer not null default 0 check (reward_cash >= 0),
  reward_pack_id uuid references pack_definitions(id) on delete restrict,
  reward_collectible_template_id uuid references collectible_templates(id) on delete restrict,
  reward_player_template_id uuid references player_templates(id) on delete restrict,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index idx_achievement_defs_cat on achievement_definitions (category);

create table user_achievements (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references user_profiles(id) on delete cascade,
  achievement_id uuid not null references achievement_definitions(id) on delete cascade,
  -- 'lifetime' for permanent goals, or 'YYYY-MM-DD' UTC for daily goals
  period_key text not null default 'lifetime',
  progress_value bigint not null default 0 check (progress_value >= 0),
  claimed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, achievement_id, period_key)
);
create index idx_user_achievements_user on user_achievements (user_id, period_key, claimed_at);

-- -----------------------------------------------------------------------------
-- Attach updated_at Triggers
-- -----------------------------------------------------------------------------

do $$
declare
  tbl text;
begin
  for tbl in
    select tablename from pg_tables where schemaname = 'public'
  loop
    execute format(
      'create trigger trg_%I_updated_at before update on %I for each row execute function set_updated_at();',
      tbl, tbl
    );
  end loop;
end;
$$;

-- -----------------------------------------------------------------------------
-- Row Level Security (RLS) Policies
-- -----------------------------------------------------------------------------

-- Enable RLS on all tables
do $$
declare
  tbl text;
begin
  for tbl in
    select tablename from pg_tables where schemaname = 'public'
  loop
    execute format('alter table %I enable row level security;', tbl);
  end loop;
end;
$$;

-- Public/Authenticated Read-Only Reference Catalogs
create policy "read_teams" on team_identities for select using (true);
create policy "read_player_templates" on player_templates for select using (true);
create policy "read_collectible_templates" on collectible_templates for select using (true);
create policy "read_pack_definitions" on pack_definitions for select using (true);
create policy "read_play_definitions" on play_definitions for select using (true);
create policy "read_set_definitions" on set_definitions for select using (true);
create policy "read_live_events" on live_events for select using (true);
create policy "read_achievement_defs" on achievement_definitions for select using (true);

-- Profiles: read public summary (for H2H/Leagues), mutate own only via API
create policy "read_profiles" on user_profiles for select to authenticated using (true);

-- Strictly user-owned tables
create policy "own_player_instances" on player_instances for select to authenticated
  using (user_id in (select id from user_profiles where auth_user_id = auth.uid()));
create policy "own_lineup_slots" on lineup_slots for select to authenticated
  using (user_id in (select id from user_profiles where auth_user_id = auth.uid()));
create policy "own_collectible_items" on collectible_items for select to authenticated
  using (user_id in (select id from user_profiles where auth_user_id = auth.uid()));
create policy "own_pack_openings" on pack_openings for select to authenticated
  using (user_id in (select id from user_profiles where auth_user_id = auth.uid()));
create policy "own_set_progress" on set_progress for select to authenticated
  using (user_id in (select id from user_profiles where auth_user_id = auth.uid()));
create policy "own_inbox_items" on inbox_items for select to authenticated
  using (user_id in (select id from user_profiles where auth_user_id = auth.uid()));
create policy "own_live_event_completions" on live_event_completions for select to authenticated
  using (user_id in (select id from user_profiles where auth_user_id = auth.uid()));
create policy "own_gameplan_slots" on gameplan_slots for select to authenticated
  using (user_id in (select id from user_profiles where auth_user_id = auth.uid()));
create policy "own_season_campaigns" on season_campaigns for select to authenticated
  using (user_id in (select id from user_profiles where auth_user_id = auth.uid()));
create policy "own_season_games" on season_games for select to authenticated
  using (campaign_id in (
    select sc.id from season_campaigns sc
    join user_profiles up on up.id = sc.user_id
    where up.auth_user_id = auth.uid()
  ));
create policy "own_user_achievements" on user_achievements for select to authenticated
  using (user_id in (select id from user_profiles where auth_user_id = auth.uid()));

-- Marketplace & Shared Multiplayer Reads
create policy "read_auction_listings" on auction_listings for select to authenticated using (true);
create policy "read_own_auction_bids" on auction_bids for select to authenticated
  using (bidder_id in (select id from user_profiles where auth_user_id = auth.uid()));
create policy "read_own_h2h_matches" on h2h_matches for select to authenticated
  using (
    player_a_id in (select id from user_profiles where auth_user_id = auth.uid()) or
    player_b_id in (select id from user_profiles where auth_user_id = auth.uid())
  );
create policy "read_leagues" on leagues for select to authenticated using (true);
create policy "read_league_members" on league_members for select to authenticated using (true);
create policy "read_league_chat" on league_chat_messages for select to authenticated
  using (league_id in (
    select lm.league_id from league_members lm
    join user_profiles up on up.id = lm.user_id
    where up.auth_user_id = auth.uid()
  ));
create policy "read_league_tournaments" on league_tournaments for select to authenticated using (true);
create policy "read_league_achievements" on league_achievements for select to authenticated using (true);
create policy "read_relevant_drives" on drive_records for select to authenticated
  using (
    offense_user_id in (select id from user_profiles where auth_user_id = auth.uid()) or
    defense_user_id in (select id from user_profiles where auth_user_id = auth.uid()) or
    tournament_id is not null
  );
