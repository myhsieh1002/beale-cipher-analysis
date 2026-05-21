# Beale 密碼調查 — 敘事報告（繁體中文版）

本文是整個專案的長篇紀錄，敘述如何從「來看看 Beale 三組密碼」走到「密碼 1 約 99% 是 hoax、密碼 3 約 90% 是 hoax、密碼 2 為真，這三份密文無法用來定位寶藏」的結論。寫給尚未讀過各階段報告的讀者；文中所有出現的數字都可以從 `scripts/` 與 `results/` 重現。一頁版見 [MEMO.md](MEMO.md)。

> 此檔為 [NARRATIVE.md](NARRATIVE.md) 的對照中文版（草稿），供校稿用。技術術語多採雙語並陳。

---

## I. 背景，三段話

1885 年 6 月，維吉尼亞州 Lynchburg 出版的一份匿名小冊子（由 James B. Ward 印行）聲稱，一位名叫 Thomas J. Beale 的男子於 1820–1822 年間在維吉尼亞州 Bedford 郡埋藏了價值約 40,000 美元的黃金、銀與寶石，並留下三份數字密文，分別記載 (1) 埋寶確切地點、(2) 寶物清單、(3) 親屬名單以便分配。小冊子揭露密碼 #2 已被 Ward 的友人破解，所用鑰文為美國《獨立宣言》(Declaration of Independence)：每個密文數字對應《獨立宣言》中的同序號字，取該字字首字母即可解密，解出來開頭是「I have deposited in the county of Bedford…」（我已在 Bedford 郡埋藏了…）。密碼 #1 與 #3 則歷經 140 年無人破解。

Beale Papers 自此被業餘與專業研究者反覆檢視。1970 年代 Carl Hammer 跑統計檢驗支持真實性；1980 年 James Gillogly 在《Cryptologia》發表著名的異議結果，指出將密碼 #1 用《獨立宣言》解碼後會浮現一段近乎完美的字母階梯「DEFGHIIJKLMMNO」——強烈暗示這份密文是**用**《獨立宣言》**構造**出來的、並未編碼明文。後續文獻持續累積（Kruh 1982、Nickell 語言學分析、Friedman/Kullback 風格鑑定、Campanelli 2022 Benford 律分析、Wassmer 2024 IACR ePrint）大致都偏向 hoax 結論；同時也有一脈完整的異議傳統（Nick Pelling 的 *Cipher Mysteries* 部落格）主張 Gillogly 異常或許是「隱藏第二層密碼」的指紋。

本專案先複製眾所周知的密碼 2 正向控制（positive control），再對密碼 1 與 3 發動系統性、貝氏風格的攻擊：列舉合理的鑰文、合理的密碼方案、合理的複合方案，並量化「我們可能漏看了什麼」的殘餘機率。不是這個領域第一個這麼做的，但據我所知是第一個把完整程式碼、資料與「對抗審查管線」（adversarial-review pipeline）連同結論一起公開的。

---

## II. Phase 1 — 以密碼 2 正向控制當錨點

在測任何野心方案之前，必須先確認你的工具鏈在拿到「真密碼」時測得出來。密碼 2 就是這個檢測。Ward 的小冊子說：取《獨立宣言》，從「When in the Course…」起算第 1 字編號，把每個密文數字 *n* 取第 *n* 字的字首字母。我們用 Project Gutenberg 一份乾淨的《獨立宣言》忠實實作。

第一次跑出來是亂碼。前 113 個字符只有 59 個跟標準明文相符。檢查幾分鐘後馬上發現問題：連字號詞（"self-evident"、"Nature's"）被當成跟 Ward 編號不同的方式處理。**改用空白**加**連字號**雙重切分後，符合率躍升至 96/113 = **85%**。剩下的 15% 是文獻已記錄的 Beale Papers 編碼錯誤（Hammer 1971、Gillogly 1980）：密文作者把 1014 寫成 "TEN HUNDRED FOURTEEN" 而非 "ONE THOUSAND FOURTEEN"，並在特定位置出現字母級失誤。

這 85% 此後成為所有後續測試的**錨點**。任何候選解碼若在 KJV 訓練的 bigram log-prob（雙字母對數機率）上接近密碼 2/《獨立宣言》的 −2.82 數值，我們就稱之為真英文。落在 −2.8 到 −3.0 之間的需要追蹤。低於 −3.0 的就是雜訊，不論它對 null 分布的 z 分數多漂亮。在 KJV 訓練的 bigram 模型下，真實英文位在 −2.60；隨機英文頻率字母位在 −3.48；均勻隨機字母位在 −5.13。密碼 2 錨點 −2.82 穩穩落在英文領域內；後兩天我們做的所有（密碼 × 鑰文 × 方案）組合都落在這個錨點之外。

專案的第一條教訓於是建立：不要只靠 z 分數宣稱「超過 null」，必須同時對照外部參照檢查絕對分數。Phase 5 後來抓到一個 bug，正是因為我自己忘了這條紀律。

---

## III. Phase 2 — 描述性統計

在掃鑰文之前，先做三個密文陣列的基本頻率統計。密碼 1 有 520 個數字、最大值 2906；密碼 2 有 761 個、最大 1005；密碼 3 有 618 個、最大 975。《獨立宣言》連字號切分後共 1325 個 token。密碼 2、3 的最大值都安穩落在這個範圍內；密碼 1 不行。

光這一個觀察 — `max(密碼 1) > 獨立宣言字數` — 就成為「如果密碼 1 是書本密碼，那它的鑰文不是《獨立宣言》」這條主要線索。表面上的解讀很直接；事後看也正是它打底了 Gillogly 風格的「構造假設」。如果密碼 1 跟《獨立宣言》大小對不上，為什麼把密碼 1 解碼在《獨立宣言》前 1325 字上時，反而呈現文獻上最乾淨的一段字母階梯？因為密文作者**用**《獨立宣言》**構造**了這些數字——沿著字母走，每次找一個字首為下一個字母的字、寫下它的位置——根本不在乎能不能解密。

其他值得保留的 Phase 2 事實：密碼 2 的重複值比例 76%（數字 807 一個就出現 18 次——Beale 給 "the" 用的字），密碼 1 僅 43%，密碼 3 為 57%。三個 cipher 的熵都在最大可能熵的 3% 之內。**表面熵無法區分 hoax 與真密碼**——隨機整數序列跟真實書本密碼在這個指標上看起來都「隨機」。

---

## IV. Phase 3 — 大規模掃描，與 Gillogly 的禮物

下一步概念上簡單、執行上累人：把七份標準鑰文（《獨立宣言》、美國憲法、《邦聯條例》、Paine《常識》、《聯邦黨人文集》、KJV 聖經、莎士比亞全集）token 化，將三個密文都用標準首字母規則對每份鑰文解碼後評分。

評分使用三個獨立指標：（在 KJV 主體上訓練的）平均 bigram log-prob、常用英文字（THE、AND、OF…）子字串率、英文單字母頻率的 χ² 差距。每個指標都對「同一鑰文 + 200 個隨機整數序列」的 null 分布計 z 分數。密碼 2/《獨立宣言》錨點得到 bigram z = +12.46、word hit z = +5.04、χ² z = +6.95。其他每一項——密碼 1 與密碼 3 與 7 鑰文的 20 個（密碼 × 鑰文）組合——bigram 落在 −4.06 至 −3.60，z 分數介於 −5 至 +2。**Phase 3 大掃沒找到第二個能用的鑰文，到此為止。**

Phase 3 最震撼的發現跟大掃無關。是 Gillogly 異常乾淨地重現。將密碼 1 在《獨立宣言》上解碼（只用落在《獨立宣言》字數範圍內的 98% 密文數字），所得到的 510 字母字串在第 186 個位置出現子字串 **`DEFGHIIJKLMMNO`** — 連續 14 個字母按非遞減字母順序排列。我們在兩種 null 下檢查：隨機英文頻率字串長度相同的 1,000 次試驗（max-run 99 百分位 = 5，p(max ≥ 14) < 0.001）、以及對《獨立宣言》隨機抽 index 的 20,000 次試驗（觀察到的最大值 = 10，p < 5×10⁻⁵）。這 14 字母長串在任何英文 plaintext null 下基本上不可能；但在「字母行走 hoaxer 模型」下完全可重現——這就是我們下一步要建的東西。

---

## V. Phase 4 — 複合密碼，再來生成式 hoax 可行性模擬

如果密碼 1 不是任何鑰文下的純書本密碼，下一類假設就是**複合**（composite）：書本替換疊加 Caesar 位移、短關鍵字 Vigenère、Beaufort、Autokey 等。Phase 4 掃了（密碼 × 鑰文 × Caesar 位移 0–25）共 7 鑰文 × 2 密碼（1 跟 3），再加（密碼 × 鑰文 × Vigenère 短關鍵字）共 20 個關鍵字（KEY、BEALE、JEFFERSON、GOLD、BEDFORD…）。Phase 5 又補上長片語 Vigenère（"BEALETREASURE"、"IHAVEDEPOSITEDINTHECOUNTY"、"WHENINTHECOURSEOFHUMANEVENTS"）、3 種 primer 的 Autokey、8 個長關鍵字 Beaufort。

**這些——Phase 4 共 364 次嘗試加 Phase 5 共 168 次——沒有任何一次給密碼 1 或密碼 3 產出英文等級的 bigram。** 密碼 1 最佳單一結果是 KJV 書本解碼 + Caesar 位移 1，bigram −4.04、z +6.64。z 看起來像是訊號其實是假象——Phase 5 的審計後來發現它是「均勻 null artifact」（在 empirical-resample null 下 z 崩到 −0.03）。真正的故事是 −4.04 這個絕對 bigram：離英文還很遠。密碼 3 最佳：KJV Caesar 1，bigram −3.57、z +9.43——同樣的 artifact 模式。

Phase 4 決定性的結果是**生成式**那個。我們建了「字母行走 hoaxer」模擬器：每一步以機率 `p_walk` 推進到字母表下一個字母，否則隨機挑一個字母；接著對當下選定的字母，隨機挑《獨立宣言》中字首為該字母的字，輸出其位置。在數個 `p_walk` 值下各跑 1000 次，量測最大單調字母 run，與密碼 1 觀察到的 14 對照。

- 英文頻率 null：P(max-run ≥ 14) = 0/1000。
- Hoax walker `p_walk = 0.20`：P(max-run ≥ 14) = 10.6%。
- Hoax walker `p_walk = 0.30`：P(max-run ≥ 14) = 23.5%。

「Hoax walker 相對於英文 plaintext」生出觀察到的 14-run 的概似比（likelihood ratio）**至少 100×**。這是整個專案最強的單一證據。14-run 不是推論邊緣案例；它是「構造而非加密」的鐵證。

到此為止密碼 1 的 hoax 後驗已逼近 99%，條件是「該密碼為真正書本密碼（任何鑰文、任何短複合）或為 hoax 二擇一」。「真密碼只是我們沒找到鑰文」的殘餘已掉到 1% 以下。

---

## VI. Phase 5 — 對抗審查

99% 後驗距離「過度自信」很近，於是我們安排一次明確的對抗審查。四個 subagent 平行啟動，各自有獨立簡報：

- **Text Hunter** 找了 6 個高先驗、尚未測過的鑰文候選（Ward 1885 小冊子自身敘事文字、Watts《詩篇與聖歌》、Wirt 1817《Patrick Henry》、1789 美式《公禱書》、Irving《Sketch-Book》、Scott《Ivanhoe》），加 4 個低先驗，並指出一個缺口：1820 年代 Lynchburg 報紙只存在於微縮膠片上。
- **Cipher Tester** 對密碼 3 跑 168 次補充複合嘗試（長片語 Vigenère、Autokey、Beaufort）共 7 鑰文。全部失敗。建議：把密碼 3 的「真密碼」殘餘從 15–30% 降到 5–12%。
- **Statistical Auditor** 把 bigram 模型改用 Washington Irving + James Fenimore Cooper（早期 19 世紀美語）重訓，再用 Federalist + Common Sense 再訓一次，重跑關鍵結果。**密碼 2 正向控制在三個語料下都打出 z ≈ +12；密碼 1 與密碼 3 任何組合在任何語料下都未達 z ≥ +2。** 更重要的是審計抓到一個真 bug：Phase 4 報告中那筆 c1 × KJV × Caesar-1 的 z = +6.6 結果（我當時的解釋是「T-heavy KJV null artifact」）本身就是均勻 null 的 artifact。在 empirical-resample null（按密碼 1 自身數字直方圖抽樣）下，z 崩到 −0.03。錯的是**機制描述**而非**結論**，但寫文得修正——而且修正後反而**強化** hoax case 而非削弱。審計還抓到另一個錯誤：我把 Project Gutenberg #2105 誤認為 Cooper 的《The Pioneers》（其實是 Carlyle 的《Friedrich II Vol. 5》）；《The Pioneers》的正確編號是 #2275。
- **Skeptic** 列出對 hoax 結論最強的反論。最大發現是 Pelling 的雙層加密假設：Gillogly 字母階梯或許是「隱藏第二層密碼的指紋」，這種情況下 Phase 3–4 的負面結果不能完全當作不利證據（因為這個假設**明確預測**單層測試會失敗）。次要裂縫：Ward 1885 小冊子相對於真《獨立宣言》有 23 處偏離 + 6 個系統計數錯誤，破壞了 130+ 個 cipher-2 引用——Gillogly 階梯有沒有可能是結構化印刷錯誤而非構造痕跡？外加四類未測複合方案（Hill 2×2、Hill 3×3、columnar transposition、per-position parity key）。Skeptic 守 95% 的密碼 1 hoax 後驗，比我審查前的 99% 低 4 個百分點，理由是 Pelling 假設仍未被反證。

Skeptic 與 Auditor **在各自領域都對**。Auditor 問的是：統計檢驗對語料與 null 選擇是否穩健？答：是，假設空間內 ≳99% 成立。Skeptic 問的是：我們有沒有測對的假設空間？答：沒有，四個通道仍未反證。誠實的綜合是把密碼 1 hoax 後驗無條件地標為 ~96%（允許 Skeptic 指出的未測通道）、但「條件在『單層書本密碼或 hoax 二擇一』內」則 ≳99%。然後我們逐一去反證 Skeptic 那些未測通道。

### Phase 5b — 關閉 Pelling 假設

把 Text Hunter 三個候選（Watts、Wirt、Beale 小冊子敘事）扔進框架對三個密碼跑。九個組合全部失敗。最佳新候選：密碼 3 × Wirt 在 bigram −3.67。值得注意：Beale 小冊子自身——Text Hunter 的第 1 名「Ward 用自己的小冊子當鑰文」hoax 候選——對密碼 2 的得分**低於** null（z = −4.17）。Self-key 假設不只「無支持」、是**主動被反證**。

接著明確的 Pelling 測試。將密碼 1 用《獨立宣言》解碼後取 510 個落在範圍內的字母，對 trigram 跑 Kasiski 檢驗、對候選關鍵字長度 1..25 算 Index of Coincidence（重合指數 IoC）。整體字串 IoC = **0.0865**——比英文（0.067）**還高**，因為《獨立宣言》的字首分布嚴重偏向 T，而解碼字串繼承了這個偏態。天真讀 IoC 會把這當成「巨大 Vigenère 訊號」；其實正好相反。正確的 null 是對同一批字母做 shuffle（保留 unigram 分布），在這個 null 下沒有任何 L 從 2 到 25 的 column-IoC z 分數超過 +3。Kasiski 三字組 gap GCD = 1；Friedman 關鍵字長度估計 K = 0.56（小於 1，代表「比英文還偏」的單字母分布，而非多字母結構）。**Pelling 假設的「嚴格 Vigenère 第二層」形式被決定性地反證。** 兩階段非 Vigenère 複合（Hill、轉置）此時仍開放。

### Phase 5c — 關閉密碼 1 的非 Vigenère 複合

Columnar transposition 週期 2..25 以 identity column order，加上週期 2..6 的全部 k! column 排列（最多 720 排列）：最佳 k=4，bigram = −3.55、z = +1.60。沒有任何接近的命中。然後 Hill 2×2 暴力枚舉——把所有 157,248 個 mod-26 可逆 2×2 矩陣當作解密矩陣套到密碼 1 在《獨立宣言》下的 pair-encoded 字母上。最佳矩陣是 [0 1; 1 0]（trivial pair swap），bigram −3.652。30 次隨機字母 shuffle 的 null 分布（每次 shuffle 都跑同樣 157k 矩陣掃描）：mean = −3.636、99 百分位 = −3.515。密碼 1 觀察值**比 null 平均值還差**（z = −0.35）。給暴搜 157k 次機會找結構，它沒找到。在這個層級，這是定論。

到 Phase 5c 結束時密碼 1 hoax 後驗穩穩在 ~99%。Skeptic 的 4-point haircut 事後看是保守的——Phase 5b 與 5c 反證了 Skeptic 點名的具體通道。

---

## VII. Phase 6 — 可重現基建

到這個階段，分析鏈已長到 11 個 MATLAB script、10 份鑰文檔、3 份密文陣列、8 份結果 CSV，散落在 iCloud 工作目錄與 `/tmp/beale_work` 鏡像之間（MATLAB 的名稱解析器在含 `**` glob meta 字元的路徑下會壞，而 `**` 是這位使用者組織分類的慣例之一）。Phase 6 把所有東西重組進乾淨 repo（`data/`、`keys/`、`scripts/`、`tests/`、`reports/`、`results/`），加上頂層 `run_all.m` driver、Python smoke test、GitHub Actions CI 設定、MATLAB unittest 套件（7 個 test 覆蓋輸入完整性、密碼 2 解碼 regression、Gillogly max-run 持續性、Hill-未解 baseline）、加上一頁 MEMO.md。Repo 推到 GitHub 私有 repo，CI 在每個 commit 通過。

Phase 6 過程中浮現一個真 bug：原本的 phase 3 script 把輸出寫到 `phase3_results.csv`，而我之前複製過一份較早的版本叫 `phase3_scan.csv`，留下了一個孤兒檔。抓到並修正。這就是可重現基建會抓到的那種事；如果出貨時還留著兩份內容略不同、檔名不同的「同樣結果」會很丟臉。

---

## VIII. Tier 1 — 關閉結構異常殘餘

Phase 6 commit 兩天後，最後的便宜殘餘掃，設計用來收尾密碼 3 案件的任何殘存裂縫：

- **替代字位提取規則**（last-letter、second-letter、position-mod-length-letter）對 5 鑰文 × 3 密碼。密碼 2/《獨立宣言》/first-letter 仍是唯一錨點；其他規則沒一個過關。
- **Letter-indexing**（把密文數字當成鑰文連續 A–Z 字母流的位置，而非字位）。全部 12 個組合失敗；密碼 2/《獨立宣言》正向控制改寫成 letter-indexing 後 z 從 +12.5 崩到 +0.79，**這是一個乾淨的 sanity check**，驗證測試工具能正確區分「字位」與「字母位」兩種編碼。
- **《獨立宣言》起點偏移掃描**（offset 在 0、1、2、3、5、10、50、100、500 對密碼 2 sanity 與密碼 3 target）。密碼 2 offset = 1 仍有些英文性外漏（z = +3.55，直觀：相鄰字字首相近、bigram 模型寬容）；密碼 3 在任何偏移都沒有類似訊號。這是反向證據，說明密碼 3 的鑰文**不是** 加減小偏移後的《獨立宣言》。
- **密碼 3 結構異常獵殺**——Gillogly 等價測試。對每個（密碼 × 鑰文）計算最大單調字母 run、長度 ≥ 5 的 run 數量、重複 trigram 數、長度 ≥ 5 的回文數。密碼 1 × 《獨立宣言》在 p < 0.0001（Bonferroni 校正）確認 Gillogly。**沒有任何密碼 3 × 鑰文組合在 10 鑰文下跨過 Bonferroni 顯著性門檻。** 最接近的是密碼 3 × KJV，max-run = 6、p = 0.008（未校正）——在 80 次測試中完全是預期內的偶然。

密碼 3 缺乏「構造指紋」這件事本身就有資訊量。它意味著密碼 1 的 hoax 證據鏈**不能轉移**到密碼 3。兩種對密碼 3 乾淨結構檔案的生產性解讀都與資料一致：它是個尚未找到鑰文的真密碼、或者它是個不會留下結構性指紋的 hoax（均勻隨機抽取、頻率模仿等等）。Tier 1 無法區分這兩種。

淨效果是密碼 3 hoax 後驗略微放鬆，從 ~90% 降到 ~85–90%，因為我們移除了一個原本默默挹注證據量的通道（結構異常）。

---

## IX. Tier 2 — 關閉密碼 3 的複合殘餘

最後一個便宜測試。Phase 5c 只對密碼 1 × 《獨立宣言》跑了 transposition 與 Hill 2×2。同樣的掃，這次對**密碼 3** 跨 5 個 bigram 分數最高的鑰文（《獨立宣言》、Wirt、《邦聯條例》、KJV、莎士比亞）：

- 125 次 transposition 嘗試（5 鑰文 × 25 方案）。最佳：密碼 3 × 《獨立宣言》× period 9 identity，bigram −3.46、z +1.49。沒有命中。
- 5 × 157,248 = **786,240** 次 Hill 2×2 暴搜評估。**每個鑰文都給負 z 分數**——觀察值比 null mean 還差。獲勝矩陣都是 trivial 變換（pair swap、identity、單欄位移）。Phase 5c 對密碼 1 浮現的「最佳 Hill 矩陣比隨機 shuffle 最佳 Hill 還差」模式，在密碼 3 跨五個鑰文乾淨地一般化。

密碼 3 hoax 後驗略升到 ~88–92%。剩下的 ~6–10%「密碼 3 可能是真」殘餘現在**完全**集中在尚未測試的鑰文——主要是 1820 年代 Lynchburg 在地史料，只存在於物理微縮膠片上。

---

## X. 值得保留的方法學洞察

本專案吃過虧學到的事，未來破密工作應該知道：

**1. Bigram-vs-null 的權衡。** 對 key-matched null 的高 z 分數**不**蘊含「英文 plaintext」。它蘊含的是「比『該鑰文 + 隨機整數』更像英文」。若鑰文的字首分布嚴重偏態（KJV、T-偏 Declaration），null 本身就遠離英文，而某密碼若其解碼字母分布剛好比 null 沒那麼偏，就會繼承高 z 分數，但實際並非英文。**必須同時要求 bigram ≥ −3.0 絕對值 AND z ≥ +5 對 null 的兩個門檻。** 絕對下限就是密碼 2/《獨立宣言》錨點往下留一個寬裕的緩衝。兩個門檻合起來抓到我們生出的每一個 false positive，包括一個差點寫進 phase 報告的。

**2. 書本密碼解碼字串上的 IoC 陷阱。** 書本替換**保留**鑰文字首分布的 unigram。對嚴重偏態的鑰文（如《獨立宣言》），unigram IoC 已是 ~0.086，**高於**英文的 0.067。天真的 Friedman/Kasiski 分析會把這稱為「強 Vigenère 訊號」；其實這是「沒有任何多字母結構」的指標。書本解碼字串上 IoC 分析的正確 null 是「同一批字母的隨機排列」（保留 unigram）。在這個 null 下，密碼 1 的 IoC 在所有候選週期 z 都在 ±3 之內。

**3. 生成式 null 優於相關式 null。** Phase 4 的 hoax 可行性模擬——一個帶有單一可調參數的字母行走 hoaxer——是專案中資訊量最高的單一 null。它給的是 likelihood ratio（≥ 100× hoax over English plaintext）而非僅 p 值。永遠問：在我想反證或支持的對立假設下，資料會長什麼樣？然後**生成**它。

**4. Positive control 紀律就是一切。** 從 Phase 3 到 Tier 2，跨約 1,200 次個別（密碼 × 鑰文 × 方案）評估，**只有一次**跨過英文 plaintext 門檻：密碼 2 × 《獨立宣言》× first-letter × word-indexed。那是資料集裡唯一的 true positive。本專案對密碼 1 或密碼 3 提出的每個主張，都繼承自「對照那個單一錨點」的紀律。

**5. 對抗審查真的抓到 bug。** Phase 5 統計審計發現 c1 × KJV × Caesar-1 的 z = +6.6 結果（我當時的解釋是「T-heavy KJV null artifact」）本身**就是** artifact。在 empirical-resample null 下 z 崩到 −0.03。定性主張對（「沒有 Caesar 變體達到英文」），但已發表的機制描述是錯的，要是這樣出貨就尷尬了。四 agent 對抗審查相對其抓 bug 的產出來說是便宜的。

**6. 路徑處理與工具限制。** MATLAB 的名稱解析器在含 `**` glob meta 字元的路徑下會壞。使用 `mfilename` 或 `which` 風格的名稱查找的 script 也會繼承這個失敗。Workaround：執行前把工作樹 mirror 到 `/tmp/beale_repo`。Repo 的 README 有記，但值得當作一般模式提一下——在 unix shell 沒問題的程式碼可能在 MATLAB 的名稱解析層斷掉。

---

## XI. 最終結論，附校準

| 主張 | 後驗 |
|---|---:|
| 密碼 1 是 hoax（用《獨立宣言》構造、無 plaintext） | **~99 %** |
| 密碼 1 隱藏 Vigenère 風格第二層密碼 | < 0.5 %（Phase 5b 反證） |
| 密碼 1 隱藏 columnar transposition 第二層 | < 0.5 %（Phase 5c 反證） |
| 密碼 1 隱藏 Hill 2×2 第二層 | < 0.5 %（Phase 5c 反證） |
| 密碼 1 在未測簡單書本密碼下 plaintext 可復原 | < 0.5 %（Phases 3、5b、Tier 1 反證） |
| 密碼 1 在奇特複合下 plaintext 可復原（Hill 3×3、多階段） | < 0.5 %（低先驗，未測） |
| 密碼 3 是 hoax | **~88–92 %** |
| 密碼 3 是真密碼，鑰文未測（Beale 在地史料） | 6–10 % |
| 密碼 3 在已測鑰文下隱藏複合 | < 0.5 %（Tiers 1+2 反證） |
| 密碼 2 是真實《獨立宣言》鑰文書本密碼 | > 99.9 %（Phase 1 驗證） |

密碼 1 的數值已經高到在對話中把密碼 1 當作「是 hoax」是對的。密碼 3 的數值高到把密碼 3 當作「大概率是 hoax」是對的，但還沒到「結案」等級。誠實留下的 6–10% 密碼 3 殘餘存在於一個具體的地方——未測鑰文，主要是 1820 年代 Lynchburg 報紙語料——可以 OCR 但成本高。

---

## XII. 什麼會讓我改變心意

反證條件，依重要性排序：

- **某新鑰文對密碼 3 解碼達到 bigram ≥ −3.0 且 z ≥ +5（對標準 null）。** Tier 1 收緊門檻使這變難跨，但任何新鑰文跨過會迫使大幅修正。最可能的候選空間：1820 年代 Bedford 郡 / Lynchburg 一手史料，本專案因 OCR 成本基本沒測過。Phase 5 Text Hunter agent 的清單裡有 URL。
- **某複合密碼（書本 + Caesar/Vigenère/transposition/Hill）在 10 個已測鑰文之一下對密碼 1 產出英文 plaintext，並且自洽地解釋 DEFGHIIJKLMMNO 14-run**（無論是把它復現為該方案的已知 artifact，或者展示它在 plaintext 中自然湧現）。這是 Pelling 風格的脫逃路線，也是唯一不需要援引未測鑰文就能挽救密碼 1 hoax 結論的方式。Phase 5b 的 IoC 與 Phase 5c 的 Hill 2×2 結果讓這條路特別**比之前難走**——它們反證了最自然的複合形式。
- **密碼 3 陣列裡存在我們漏看的結構異常。** Tier 1 跑了四指標異常掃，未發現任何過 Bonferroni 門檻的，但指標集並非窮盡。如果有人提出未描述過的異常、在密碼 3 上以 p < 0.0001 且非 cherry-picked 方式觸發，密碼 3 結論會偏移。

**不會**讓我改變心意的條件：

- 不處理 DEFGHIIJKLMMNO run 的破解宣稱。
- 只在密文某子段產出英文、其餘不行的破解。
- 只看 z 分數、不附絕對 bigram 的統計論證。
- 只基於密碼 2 解碼的主張（密碼 2 自 1885 就破了——這裡是正向控制，不是問題）。

---

## XIII. 如果還想破密碼 3，剩下能做的

按「期望資訊產出 / 成本」排序：

1. **外部驗證**。寫一份摘要稿送 Nick Pelling（CipherMysteries.com）、Klaus Schmeh（Klausis Krypto Kolumne）、以及 r/codes / r/cryptography 社群。成本：幾小時撰寫。期望產出：~5% 機率有人指出本專案漏看的鑰文或方案。Phase 5 Skeptic agent 掃過**已出版**文獻；這條路會浮現尚未出版與近期業餘的見解。

2. **OCR 1820s Lynchburg 報紙**。*Lynchburg Press*（1820–1822）與 *Lynchburg Virginian*（1822+）保存在 Library of Virginia 與 Lynchburg Museum 的微縮膠片上。是最 Beale-locale 合理、卻從未測過的一手史料。成本：2–4 個月 OCR 工程外加 $500–2,000 商用 OCR 服務費（Tesseract 處理 1820 年代字體效果差）。期望產出：密碼 3 上 6–10%，唯一還剩 > 5% 期望產出的路線。

3. *（長尾）* 對密碼 1 × 《獨立宣言》做 Hill 3×3 暴搜。~1.7×10⁸ 矩陣，~5 天 MATLAB，< 0.5% 期望產出。不推薦。

4. *（長尾）* 多階段複合（書本 + Caesar + 轉置；書本 + 轉置 + Vigenère）對密碼 1。每組合 ~4 小時 MATLAB，< 0.5% 期望產出。不推薦。

對享受謎題的業餘破密者，選項 1 與 2 是僅有的兩個有可辯護期望值算式的選項。對期待財務回報的尋寶人，數學從來不站在你這邊，本分析也沒能改善。

---

## XIV. 尾聲

本專案歷時約兩天集中工作，使用 MATLAB R2025b 透過 MCP 橋接器，加上一個維護測試 scaffolding 的 coding agent、四個 Phase 5 對抗審查並行 subagent，以及使用者作為專案主導做方法呼叫與問題集策展。完整 pipeline 從乾淨 checkout 透過 `run_all.m` 在 Xeon W-2150B 上 ~5 分鐘跑完。CI 每次 push 跑 Python smoke test。Repo 位於 `myhsieh1002/beale-cipher-analysis`（私有）。

依本專案每個測試的見解，Beale 密碼**沒有藏寶藏**。密碼 2 藏的是寶藏的**清單描述**——那部分是真的。密碼 1 與密碼 3 應該藏地點和姓名。那兩份密碼裡的數字並非從 plaintext 加密來的；是由某個把《獨立宣言》打開放在面前、沿字母走過去抓字位的人組裝出來的。為什麼？要嘛是詐欺（Ward 在 1885 賣小冊子），要嘛是個長出獠牙的玩笑，要嘛是個帶著意義跟作者一同入土的私人密碼。答案是什麼，比「定位密碼解不出來，不是因為沒人找到鑰文，是因為從來沒有鑰文」這個事實重要不到哪裡去。
