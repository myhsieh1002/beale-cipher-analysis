# Beale Cipher Research Plan

## 研究定位
建立一套可重複驗證的 Beale Cipher 破解與真偽分析流程。研究不只追求直接破解第一與第三密碼，也同時評估其是否具有真實自然語言加密結構，或可能是歷史性偽作。

## 核心問題
1. 第一、第三密碼是否具有自然語言加密後的統計特徵？
2. 它們是否可能使用某份 key text 進行 book cipher 編碼？
3. 若非單純 book cipher，是否存在複合加密、分段加密、offset、版本差異或後處理轉換？
4. 第一與第三密碼是否可能本身沒有可解明文？

## 工具架構
- Claude Code：主控程式撰寫、檔案管理、批次測試、報告生成。
- MATLAB MCP：數值分析、entropy、frequency distribution、Zipf curve、clustering、visualization。
- ChatGPT：研究假說、候選文本策略、結果解讀、agent prompt 設計、論文式整理。

## Phase 1：資料清理與 positive control
- 建立三份 cipher 的 clean numeric array。
- 建立 key text tokenizer。
- 以第二密碼 + Declaration of Independence 重現已知解碼結果。
- 確認數字索引、word counting、punctuation handling 與錯誤修正策略。

成功標準：第二密碼可穩定解出已知明文。

## Phase 2：描述性統計與密碼結構分析
對三份密碼計算：
- length
- min/max
- unique count
- duplicate ratio
- Shannon entropy
- top repeated numbers
- frequency distribution
- low/high index distribution
- comparison with random sequences
- comparison with simulated book ciphers

目的：判斷第一、第三是否與第二同源，或是否更接近隨機數列／人工填數。

## Phase 3：候選 key text 大量測試
候選文本類別：
1. 美國建國文本：Declaration of Independence, U.S. Constitution, Articles of Confederation, Federalist Papers。
2. 19世紀常見文本：King James Bible, Shakespeare, Pilgrim's Progress, Poor Richard's Almanack。
3. 維吉尼亞／共濟會／軍事／測量相關文本：Virginia state documents, Masonic manuals, military handbooks, land survey manuals。
4. 地方文本：Bedford County / Lynchburg / Virginia 相關地方報紙、小冊子、地名錄。

測試流程：
key text → tokenize → number-to-word index → first-letter extraction → candidate plaintext → scoring。

評分指標：
- English letter frequency score
- vowel/consonant ratio
- common word count
- bigram/trigram likelihood
- word segmentation plausibility
- semantic keyword proximity
- AI semantic plausibility review

## Phase 4：複合加密假說測試
若單純 book cipher 無效，測試：
- book cipher + Caesar shift
- book cipher + Vigenere
- book cipher + homophonic substitution
- modulo 26 conversion
- line/block segmentation
- offset correction
- alternate word counting schemes
- first/last/second-letter extraction
- proper noun / coordinate / map-index hypotheses

## Phase 5：四 agent 協作流程
1. Text Hunter：蒐集候選 key documents。
2. Cipher Tester：執行 book cipher 與變形測試。
3. Statistical Auditor：執行 entropy、frequency、randomness 檢查。
4. Skeptic / Hoax Detector：專門檢查偽作可能性與過度解讀。

## Phase 6：輸出成果
- 三份 clean cipher text files
- MATLAB analysis scripts
- candidate key text database
- automatic scoring table
- visual statistical report
- preliminary research memo
- reproducible GitHub repository structure

## MVP 版本
1. 清理三份 cipher 數字檔。
2. 第二密碼重現解碼。
3. 三份密碼統計比較。
4. 測試 10 份高優先 key texts。
5. 產出 preliminary report。
