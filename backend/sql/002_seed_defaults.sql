-- BalKadam — Kids Learning & Sanskar (1-6 Saal)
-- Seed Default Data (Pricing Ladder v2.0.1, Master Habits, Manifests & App Config)

INSERT INTO pricing_plans (
  code, name, tier, billing_type, duration_days, max_child_profiles,
  amount_paise, currency, includes_voice_studio, includes_pdfs,
  includes_future_updates, module_scope, is_early_bird, is_active, display_order
) VALUES
  ('free_starter',       'Starter (Free)',               'free',     'free',     NULL, 1,     0, 'INR', 0, 0, 0, 'free_sample', 0, 1, 0),
  ('pass_3m',            '3-Month Trial Pass',           'good',     'one_time',   90, 1, 14900, 'INR', 1, 0, 0, 'all',         0, 1, 1),
  ('annual_launch',      'Annual Family Pass (Launch)',  'better',   'annual',    365, 3, 29900, 'INR', 1, 1, 0, 'all',         1, 1, 2),
  ('annual_regular',     'Annual Family Pass',           'better',   'annual',    365, 3, 39900, 'INR', 1, 1, 0, 'all',         0, 1, 3),
  ('lifetime_early',     'Founding Lifetime (7-Day)',    'best',     'one_time', NULL, 3, 79900, 'INR', 1, 1, 1, 'all',         1, 1, 4),
  ('lifetime_regular',   'Founding Lifetime Pass',       'best',     'one_time', NULL, 3, 99900, 'INR', 1, 1, 1, 'all',         0, 1, 5),
  ('pack_mythology_199', 'Mythology Pack (Downsell)',    'downsell', 'one_time', NULL, 1, 19900, 'INR', 0, 0, 0, 'mythology',   0, 1, 10),
  ('pack_nature_199',    'Nature Pack (Downsell)',       'downsell', 'one_time', NULL, 1, 19900, 'INR', 0, 0, 0, 'nature',      0, 1, 11)
ON DUPLICATE KEY UPDATE
  amount_paise = VALUES(amount_paise),
  is_active = VALUES(is_active),
  updated_at = CURRENT_TIMESTAMP;

INSERT INTO default_habits_master (
  id, slot, title_hi, title_en, icon_key, is_free_starter, display_order, is_active
) VALUES
  ('habit_morning_pranam', 'morning',   'सुबह उठकर प्रणाम बोलना',         'Morning Pranam to elders',   'pranam',     1, 1, 1),
  ('habit_brush_teeth',    'morning',   'अच्छे से ब्रश करना',              'Brush teeth properly',       'toothbrush', 1, 2, 1),
  ('habit_wash_hands',     'afternoon', 'खाने से पहले हाथ धोना',          'Wash hands before meals',    'hands',      1, 3, 1),
  ('habit_magic_words',    'afternoon', 'Please, Sorry, Thank You बोलना', 'Use Magic Words kindly',     'heart',      0, 4, 1),
  ('habit_tidy_toys',      'evening',   'खेलने के बाद खिलौने समेटना',     'Tidy up toys after play',    'toys',       0, 5, 1),
  ('habit_water_plants',   'evening',   'पौधों और पक्षियों को पानी देना', 'Water plants / help birds',  'leaf',       0, 6, 1),
  ('habit_night_brush',    'bedtime',   'सोने से पहले ब्रश करना',         'Brush teeth before bedtime', 'moon',       0, 7, 1),
  ('habit_good_night',     'bedtime',   'मम्मी-पापा को Good Night बोलना', 'Say Good Night lovingly',    'stars',      0, 8, 1)
ON DUPLICATE KEY UPDATE
  title_hi = VALUES(title_hi),
  title_en = VALUES(title_en),
  display_order = VALUES(display_order);

INSERT INTO default_content_manifests (
  pack_id, version, schema_version, lang, cdn_url, content_hash, size_bytes, is_free_sample, min_app_version
) VALUES
  ('mvp_mythology', '1.0.0', 2, 'all', 'https://cdn.balkadam.vibears.in/packs/mvp_mythology/1.0.0/pack.json', '0000000000000000000000000000000000000000000000000000000000000000', 1800000, 1, '1.0.0'),
  ('mvp_nature',    '1.0.0', 2, 'all', 'https://cdn.balkadam.vibears.in/packs/mvp_nature/1.0.0/pack.json',    '0000000000000000000000000000000000000000000000000000000000000000', 6200000, 1, '1.0.0')
ON DUPLICATE KEY UPDATE
  cdn_url = VALUES(cdn_url),
  size_bytes = VALUES(size_bytes);

INSERT INTO app_config (config_key, config_value) VALUES
  ('pricing_phase', JSON_OBJECT(
    'phase', 'mvp_launch',
    'active_annual_code', 'annual_launch',
    'active_lifetime_early_code', 'lifetime_early',
    'active_lifetime_regular_code', 'lifetime_regular',
    'max_trial_days', 7,
    'upgrade_3m_to_annual_window_days', 30,
    'upgrade_annual_to_lifetime_window_days', 60
  )),
  ('compliance', JSON_OBJECT(
    'dpdp_policy_version', '1.0',
    'min_app_version', '1.0.0',
    'account_deletion_url', 'https://balkadam.vibears.in/delete-account',
    'gift_box_external_url', 'https://balkadam.vibears.in/gift',
    'play_alt_billing_enabled', true
  ))
ON DUPLICATE KEY UPDATE
  config_value = VALUES(config_value);
