import sys
import io
if hasattr(sys.stdout, 'reconfigure'):
    sys.stdout.reconfigure(encoding='utf-8')

from extractor import HinglishIntentExtractor, build_confirmation_message

def test_multiaction_extraction():
    # Prompt sample: "Aaj 6 mistri, 4 helper aaye. 20 bag cement aaya aur Raju ko 800 diya"
    text = "Aaj 6 mistri, 4 helper aaye. 20 bag cement aaya aur Raju ko 800 diya"
    res = HinglishIntentExtractor.extract_actions(text, site_name="Green Villa (Site A)")
    actions = res["actions"]
    print("Test 1 Actions:", actions)
    assert any(a["type"] == "labour" and a["trade"] == "mistri" and a["count"] == 6 for a in actions)
    assert any(a["type"] == "labour" and a["trade"] == "helper" and a["count"] == 4 for a in actions)
    assert any(a["type"] == "material" and a["item"] == "cement" and a["quantity"] == 20 for a in actions)
    assert any(a["type"] == "expense" and "Raju" in a["payee"] and a["amount"] == 800 for a in actions)
    
    confirm = build_confirmation_message(actions, site_name="Green Villa (Site A)")
    print("Test 1 Confirmation:\n", confirm)
    assert "✅ Logged for Green Villa (Site A):" in confirm
    assert "6 Mistri attendance" in confirm
    assert "20 bags Cement received" in confirm
    assert "₹800 paid to Raju" in confirm

def test_progress_and_subcontractor():
    text1 = "Plumber ne bathroom fitting complete ki"
    res1 = HinglishIntentExtractor.extract_actions(text1)
    print("Test 2 Subcontractor:", res1["actions"])
    assert any(a["type"] == "subcontractor_task" and a["status"] == "completed" for a in res1["actions"])

    text2 = "Ground floor column casting 80% complete ho gaya"
    res2 = HinglishIntentExtractor.extract_actions(text2)
    print("Test 3 Progress:", res2["actions"])
    assert any(a["type"] == "progress" and a["milestone"] == "column" and a["percentage"] == 80 for a in res2["actions"])

def test_payments_and_requirements():
    text1 = "Sharma ji ne 50,000 diya"
    res1 = HinglishIntentExtractor.extract_actions(text1)
    print("Test 4 Payment received:", res1["actions"])
    assert any(a["type"] == "payment" and a["amount"] == 50000 and a["direction"] == "received" for a in res1["actions"])

    text2 = "Client ko modular kitchen chahiye, budget 2 lakh"
    res2 = HinglishIntentExtractor.extract_actions(text2)
    print("Test 5 Requirement:", res2["actions"])
    assert any(a["type"] == "requirement" and a["budget"] == 200000 for a in res2["actions"])

def test_site_switch_and_fetch():
    text1 = "Site B par switch karo"
    res1 = HinglishIntentExtractor.extract_actions(text1)
    print("Test 6 Site Switch:", res1["actions"])
    assert any(a["type"] == "site_switch" for a in res1["actions"])

    text2 = "Latest drawing bhejo"
    res2 = HinglishIntentExtractor.extract_actions(text2)
    print("Test 7 Fetch drawing:", res2["actions"])
    assert any(a["type"] == "fetch" and a["what"] == "drawing" for a in res2["actions"])

if __name__ == "__main__":
    print("Running extractor tests...")
    test_multiaction_extraction()
    test_progress_and_subcontractor()
    test_payments_and_requirements()
    test_site_switch_and_fetch()
    print("\nALL AI EXTRACTOR TESTS PASSED SUCCESSFULLY! ✅")
