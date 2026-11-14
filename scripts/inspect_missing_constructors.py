import os

screens_dir = r"d:\my_business\babu\calling_translate\flutter_apps\voice_translator_app\lib\src\screens"
files = [
    'boost/boost_post_wizard_dialog.dart',
    'create_composer_modal.dart',
    'mesh/mesh_onboarding_modal.dart',
    'profile/about_me_bottom_sheet.dart',
    'video_notifications_sheet.dart',
    'community/community_members_screen.dart',
    'community/community_settings_screen.dart',
    'exchange/p2p_agent_profile_screen.dart',
    'full_video_player_screen.dart',
    'marketplace/marketplace_product_detail_screen.dart',
    'mesh/mesh_conversation_screen.dart'
]

for f in files:
    p = os.path.join(screens_dir, f)
    with open(p, 'r', encoding='utf-8') as fp:
        lines = fp.readlines()
    print(f"=== {f} ===")
    for i, line in enumerate(lines[:35]):
        if any(k in line for k in ['class ', 'const ', 'final ', '({', 'required']):
            print(f"  L{i+1}: {line.strip()}")
