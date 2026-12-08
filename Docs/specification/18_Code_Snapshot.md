# コードスナップショット識別子

調査日 2026-12-06。branch `ver6`、HEAD `0ce5c9e29f0e85c3f2c60fca626fb3b9bd99b8ef`、`git diff --binary` の SHA-256 `f43c682f086bce56311af0f0bf903267b77b32f241abed25788e91564f019772`。以下は追跡・未追跡を含む Grow、Tests、Config および project ファイルの実体 SHA-256。仕様文書自身と個人データは対象外。SHA は内容識別用であり Git object ID ではない。

## 2026-12-06 推送済みコミットとの照合

再現可能なコード基準は Git commit `37271c3ba8808a83c86841b844f1783d6000ee78`（`ver6` とローカル追跡参照 `origin/ver6` が同じ commit を指す）。本表の89項目すべてが本輪照合時のファイル SHA-256 と一致。うち86項目は当該 commit の Git blob と一致した。残る `Grow/.DS_Store`、`Grow/Resources/.DS_Store`、`Grow/Resources/Images/.DS_Store` は Git 管理外のローカル Finder メタデータであり、この commit から復元できない。アプリのソース・設定・テスト・資産としてカウントしない。

初回の HEAD と diff hash は当時未コミットだった調査対象を記録した履歴であり、現在 `git diff` が同じ値になるという意味ではない。今回の照合は各実体の SHA-256 を表と比較し、Git 管理対象について `git ls-tree -r 37271c3...` の blob ID と現ファイルから計算した Git blob ID を照合した。ネットワークへの再問い合わせは行っておらず、`origin/ver6` はローカルの追跡参照で確認した。仕様文書自体は本表の対象外。

| パス | SHA-256 |
|---|---|
| `Config/Exhibition.xcconfig` | `f6ec03a2e7d36da86db7211aa60877f053cc204a85c373280160610375aa7801` |
| `Grow.xcodeproj/project.pbxproj` | `89a06420c70191afed044cf992204a54476a5e524d7c79469508fb03161b5d24` |
| `Grow/.DS_Store` | `7995058fabfe06101bdc43969bf583beda75c7eb3b0b6584f3d16fe59df3c8e7` |
| `Grow/App/GrowApp.swift` | `269a4f0a7679b4aaebf4a679ba612f6cb3d0d2627a2a2a8d96b2a39f3b27b23b` |
| `Grow/App/GrowAppState.swift` | `70a3900683ebfc30386f0e1b7e93dfa29685197494390e19826c0076b2f0aa1f` |
| `Grow/App/PreviewSupport.swift` | `817e8af0af254ca69247dbe15646b5128fbc7e2b3a581c9feaca9161acad7da7` |
| `Grow/Components/GrowButton.swift` | `78754370af3821633c052ba631eb8b43bbff2f86fb281e553ed5b303461b601c` |
| `Grow/Features/AddGrowth/AddGrowthView.swift` | `f9766e9a28f9fef4fcd03ea42a7d348766ecd74f57f50e7f5b8f0fb399afff2e` |
| `Grow/Features/AddGrowth/GrowthOrganizer.swift` | `1d8b280c8beabbac2a7c5a8757582649a206098fc459af3c33ced810729ca9f1` |
| `Grow/Features/AddGrowth/SkillExtractionView.swift` | `159d989ec191dee33837cf45f901ef97a7657123e84b86fb84dce4857dcaa847` |
| `Grow/Features/GrowthHistory/GrowthOverTimeView.swift` | `6446d1d49d3fa2931b1c1e8355daeb24e3e2ac2d6ad000321cd6a541f6a5722b` |
| `Grow/Features/Map/ConstellationWorldView.swift` | `f86bb33facb3ba2d6ee96bbd7352a4b023ee2cbb6d3bcd2115022e3b7432dfd7` |
| `Grow/Features/Map/HomeMapView.swift` | `ea01a6987ee4834b140582483a2d22938bf548d98e4ea20f0dd5f7c1f2a85db1` |
| `Grow/Features/Map/IslandOverviewView.swift` | `af8c789c94a0720bda99f7d4765b42e6a1016434b29a1ee974270c837a6daa43` |
| `Grow/Features/Map/MeView.swift` | `df6d0a333d4ba5ae9f101c1a22532c282079d68c00f905112809e877d8ab3b6e` |
| `Grow/Features/Map/ReflectionChatView.swift` | `9d8870bdf2bd688be739413aab58ca9cfe57e230ba0bf0cc6209a5a6a51af71e` |
| `Grow/Features/Map/SkillMapUpdatedView.swift` | `60244b371b25d804368af63620f1595e95d6e9b33ebc940e9bff65e84de5fb33` |
| `Grow/Features/Map/WorldView.swift` | `6e7d0712d41ce9c297bb1c9c96c4df0c09a9bfe88b8127f9050df91d4d1e8ea9` |
| `Grow/Models/ConstellationLayout.swift` | `891cd9b06b2467810c992184308e611d0400376d8055a01ba602f14b15b4f805` |
| `Grow/Models/GrowthWorld.swift` | `ddb68cf61afe7b770453de39fae747723175ec0ece68c8c31dad6578033f4d70` |
| `Grow/Models/MimoGreeting.swift` | `bb49ffb0b8eba5a6f1a9722b6306c89e4b27e161290be84d919a5a255758e48e` |
| `Grow/Models/WorldVisualStyle.swift` | `f77cea62440cf6b219e04515924b5565ae5f09c3fe660ed169646254841db10b` |
| `Grow/Resources/.DS_Store` | `1dbd8641406fd3e2a64445b00d842fd91e306e349675e286598ccf65d8678ffb` |
| `Grow/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png` | `e413df2b4d0513a5e97fd3cb150421e05a38cad0ebb5ca45efa23acd6ca53428` |
| `Grow/Resources/Assets.xcassets/AppIcon.appiconset/Contents.json` | `3725fefca1cc2f15dcff52b03b7db47884c8141e5be1d4e559367b76117f8c48` |
| `Grow/Resources/Assets.xcassets/Contents.json` | `0fd49ba3c3585c709678e0046a821c3c60685ec7063720d30d3a3448be3a208b` |
| `Grow/Resources/Assets.xcassets/MorningReminderIcon.imageset/Contents.json` | `e4b5bd6ed78668b4281364c61aaca0c8a2961afe0fc432d3aeb5c375f2339d18` |
| `Grow/Resources/Assets.xcassets/MorningReminderIcon.imageset/MorningReminderIcon.png` | `e413df2b4d0513a5e97fd3cb150421e05a38cad0ebb5ca45efa23acd6ca53428` |
| `Grow/Resources/DesignTokens.swift` | `ae1baf29d07c2787b3346a70d1b2c3452d4f551a919711462dfb01cb96519f4e` |
| `Grow/Resources/Images/.DS_Store` | `2514deaf57fd50c8516e19b3090b073472f09a0227bd87177b93c2fe42c02334` |
| `Grow/Resources/Images/app_icon.webp` | `e191d2f772a8d621e81a29330e0d30b61ed868026cce5ee6f061954494325d8c` |
| `Grow/Resources/Images/growth_01_home.png` | `daf3b774d4716856306120df85d35f18bb65f6138a9bc1aea8a0a2c1899b5d6c` |
| `Grow/Resources/Images/growth_add_ai_assistant.png` | `1ad7c1f680239618f5018aedc05ee9f8328b769267171ce07c263080e426cb17` |
| `Grow/Resources/Images/growth_add_camera.png` | `a775e1fca493c6cd21bede5e5687bd132520303e69c486680aaccd1ac082d7f8` |
| `Grow/Resources/Images/growth_add_hero_cat.png` | `f02006fb5c644166acf34297c9e70f3721c8c762ae02838639d4da4203a24033` |
| `Grow/Resources/Images/growth_add_plant_island.png` | `f12c022134bb32d7948655c3de2639dc428af609851684380415f9a777056a5f` |
| `Grow/Resources/Images/growth_career_island.png` | `6763ee15ae902c0926041a45736b6e1122a3b48ba886a11ce925849729596a2a` |
| `Grow/Resources/Images/growth_homeChest.png` | `f364d2441ff5083a25ecc032d068d7f32ec16e0e09b13190c0d95692bc338e25` |
| `Grow/Resources/Images/growth_homeDiary.png` | `f1417f18787831f524bd922745a02f56d21ce540dac96f0d82e99af2e4d621e3` |
| `Grow/Resources/Images/growth_homeLamp.png` | `52bf33a8862b545a14b970ce551519dc270c19b1730c93cb96bab54f3f1e9050` |
| `Grow/Resources/Images/growth_homeLetter.png` | `1a91e204f50c39ca08d8dbf1579299954b1976589af3e80cc7aaaae6c5fe2bd9` |
| `Grow/Resources/Images/growth_homeSeaBg.png` | `5e9460c3baaab6f0fa3ddaf3d7523c8ae9df50a25cafe02134a9e8c466158a0e` |
| `Grow/Resources/Images/growth_home_sea_bg.png` | `b5cff72e2181ca91101794897b7e8b253ae37f3e79968beba39b486b7be30754` |
| `Grow/Resources/Images/growth_island_career.png` | `a3b5c51260ed17c8092fbc2b1ce83f36919b25468b023de17d09a41a424420f9` |
| `Grow/Resources/Images/growth_island_creativity.png` | `9dac7fe487274120540b672e3b9d4b590fdf569edd578f42153dc62ec9646b3d` |
| `Grow/Resources/Images/growth_island_health.png` | `514e952877e656ed2f0f12c7aa47edd2facebd201fae51be4727f750f7f02da3` |
| `Grow/Resources/Images/growth_island_mind.png` | `880cead90eb1fcdf220119d8e689940527a892e45d5a8ca310901e8b45a49898` |
| `Grow/Resources/Images/growth_island_photography.png` | `69072af410f182fad863206e278aec0a99a0c92959c8c57b6256b95ed574039b` |
| `Grow/Resources/Images/growth_island_relationships.png` | `47fff79443981c0d84d11bd9bfc679d0658546f99d535566ff5f4af5af399ae0` |
| `Grow/Resources/Images/growth_mascot_cat.png` | `bd8d88b2b56727bb7124b98a6d5d245e8137994bb7f020cbef9d56a35eb21904` |
| `Grow/Resources/Images/growth_photography_island.png` | `7a01c6ddb92bd9335cf4fb0e98ccb9cdea2ac00692caa2bda29877866f46f5b1` |
| `Grow/Resources/Images/island_lv1.png` | `932c99e4821f68ea862db6ee1fcfe21c1de686e73e0b7ff317e719f780c468d1` |
| `Grow/Resources/Images/island_lv2.png` | `3dd039356bd59345f551dc6db3ded922a98c3517aca44e874d5dd6a84b57aa04` |
| `Grow/Resources/Images/island_lv3.png` | `b4fd735e5ff43a6d4e83759a22756918971116ee0afdf0a4c225e3a272f5583e` |
| `Grow/Resources/Images/island_lv4.png` | `3add9e1389ce968aed244d796d493e2451bd1bac8ba10cc660adc873e5516364` |
| `Grow/Resources/Images/island_lv5.png` | `399c84aa37d2da5468153746f8f693e5a4a21f28b36af3588ec10d017189df7d` |
| `Grow/Resources/Images/island_lv6.png` | `22020a3fa95834417c6441c161473fe6b9cbf992b60c7e543f7a8942eae93f18` |
| `Grow/Resources/Images/island_lv7.png` | `15acc6a0e1433d027df7215d995a9b72a0f3f70743dfb84e926b718d9ded0776` |
| `Grow/Resources/Images/kraft_letter_paper.png` | `b3e520a20e0375ae871fc8d72f0e9f992c7967d258d5751d574cdf58a18fe5fa` |
| `Grow/Resources/Images/mimo_orb.gif` | `c03aa610a5b2afe968647f9a1b0f26045b83acb639766cec51f9114ff315ba93` |
| `Grow/Resources/Images/mimo_orb.svg` | `f3b9ae3fb0a2368f8880ef1de0dbfee8775ec324194b55ba819ad71f522e9de8` |
| `Grow/Resources/Images/mock/growth_add_mock.png` | `cc5d1f732d3484d9e023624190d9fc348bd1c32827ad6254232cfc80a826758a` |
| `Grow/Resources/Images/mock/growth_career_mock.png` | `a41745409fb9c037105c6e9fd40e5f57cacf73a33488ea2531cfc40336a17a1a` |
| `Grow/Resources/Images/mock/growth_home_mock.png` | `724d18fa0a79cd51a0be94fb2ea437887bf15f75338ba8489563e76ab13444d7` |
| `Grow/Resources/Images/mock/growth_photography_mock.png` | `888f06ed5bdd4c5a5115065f7cc4ebbfee033b30f2f1f0f06247641d9672e9d8` |
| `Grow/Resources/Images/mock/growth_timeline_mock_app.png` | `c64971c12fe8e9d2dd19a22971df4d90f3a7d73b8f9eaebc61608147fe73aa28` |
| `Grow/Resources/Images/mock/growth_timeline_mock_web.png` | `8ca7d06660a67b9a14ee505d8efc74240ae46fc8928d4fff2814ebabc78368c7` |
| `Grow/Resources/Images/reward_dock_boat.png` | `463346e549a5042fb66a1335cd2e9bcd5ac5f8556a6eda3daec29100f78ca5b3` |
| `Grow/Resources/Images/reward_double_palms.png` | `46b9878602c9c1d050521bfc058d915a4a7e1abd4ef1e0de6ba27ee544ae8c71` |
| `Grow/Resources/Images/reward_garden_gazebo.png` | `457b32b1bba4452e3290021a66a6096ba01aa3dad5bb3a840a6bacdd7657b9bd` |
| `Grow/Resources/Images/reward_lounge_chair.png` | `5dd290d351615f3992c807ed863b6f6a92d7277fe545e7c09682fe5c4799d60a` |
| `Grow/Resources/Images/reward_lounge_terrace.png.png` | `feb7d3f785fb929f70b22d6fd95db182341acfa451b09fac62d467e0be7cfa98` |
| `Grow/Resources/Images/reward_mediterranean_villa.png` | `ec8f1b38e935af8963cefdbe255ff2e142cac034ac8069edf528b0421848ce05` |
| `Grow/Resources/Images/reward_palm_tre.png` | `eb73667490745412058758143ad46c2758307a2b7e79b997b2d6a423021edd76` |
| `Grow/Resources/Images/reward_stone_house.png` | `a811bb69a96c3cdbd3cd340edd4126635afbbd417dbac2e438c3ef7b31624649` |
| `Grow/Resources/Images/reward_stone_house_vines.png` | `19507833d55bd5ea320a4d385bccbd742a7992d8f69dffdd16d412fe78e4efd8` |
| `Grow/Resources/Images/reward_tropical_hut.png` | `8fcbe9368977af37082fb48eadefb6fea80c2cba90794984d0d4bcab4782a3a1` |
| `Grow/Resources/Images/reward_upgraded_dock_boat.png` | `9f6dafe1dc138ffaaa1977fa0d03f920f59467c10cfba2e6db00cf115f1b6fc0` |
| `Grow/Resources/Images/reward_waterfall_pool.png` | `10e8160e99f8b7fc1e42c9600b1d7c4deefd692565a81b2dfd2f3d62145276ef` |
| `Grow/Resources/Localizable.xcstrings` | `6a36c214174b42d12960472851c9ac3544549a3c913959a2e997a004d5463865` |
| `Grow/Resources/Localization.swift` | `2e36bdd87cbefe47ea89bf49fbefb756429ca5268f0cd2d78f1720c75cc80809` |
| `Tests/AIExecutionDiagnosticsTests.swift` | `dba26208a21b8b6c3520b025beeae8a44cf883b3a0964b6dac7fdf9bf5894df2` |
| `Tests/ConstellationLayoutTests.swift` | `24e6c6ca02dc1cd141af787834146ec51e219cc34089cdf18027a4bdeeec926b` |
| `Tests/FoundationModelsLiveTests.swift` | `9e06e2cefbcc9bf0f2320d5e703952a88ff8843b368724732ddbda88a0516d8d` |
| `Tests/MimoGreetingTests.swift` | `9abca9b6f629823bef70ff7eb43f73f7c834cc68f6da21a80ee92b3c4620b0cf` |
| `Tests/Phase1WorldTests.swift` | `0efba2afb8e096bab73569f84a6e7ab57e36794f9950dba9d3a9b3eee70946e6` |
| `Tests/WorldVisualStyleTests.swift` | `5d1e9344f356c683e85f62afb2374f2a0109e9ae646af46540f51082674b754e` |
| `Tests/run-ai-diagnostics-tests.sh` | `10cc3ed00629dbb918e39109573d7c076ed513558b7f6d168ccc98d4113bf26e` |
| `Tests/run-foundation-live-tests.py` | `da6adcf3187b24574b1f2725be3db8cdaac6c85ec4eb0af93533a9dd07c15257` |

## 2026-12-07 作業中の差分

本輪は `f428741` を基準として、Energy 数値の表示・Feedback・回顧AI入力と一部テーマ色、該当テスト・仕様を作業ツリーで変更した。上記 SHA-256 一覧と `37271c3` は以前の監査用スナップショットであり、変更後のコードと一致するとは主張しない。新しい確定 commit は未作成。

## ver7 データ保護作業中（2026-12-08）

基準 commit `bb96d29c66a3462d6b0dd919baed67e55b3bc546`、開始時 worktree clean。未コミット実装と検証の範囲・残課題は [監査記録](../audit/08_Phase1_Data_Protection.md) を参照。既存スナップショットの実行結果を新規検証済みと解釈しない。
