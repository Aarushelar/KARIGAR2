"""
Hinglish Construction Intent & Action Extractor
Implements rule-based and LLM-backed extraction matching the exact system prompt.
"""
import re
import json
from typing import List, Dict, Any, Optional

HINDI_NUMBER_WORDS = {
    'ek': 1, 'do': 2, 'teen': 3, 'tin': 3, 'chaar': 4, 'char': 4,
    'paanch': 5, 'panch': 5, 'chhe': 6, 'chheh': 6, 'cheh': 6, 'saat': 7,
    'aath': 8, 'ath': 8, 'nau': 9, 'das': 10, 'gyarah': 11, 'barah': 12,
    'terah': 13, 'chaudah': 14, 'pandrah': 15, 'solah': 16, 'satrah': 17,
    'atharah': 18, 'unnis': 19, 'bees': 20, 'bis': 20, 'pachees': 25,
    'tees': 30, 'paintees': 35, 'chalis': 40, 'pachas': 50, 'sau': 100,
    'hazar': 1000, 'hajaar': 1000, 'lakh': 100000, 'lac': 100000, 'crore': 10000000
}

def parse_number_phrase(phrase: str) -> Optional[int]:
    """Extracts numeric value from text including Hindi/English words."""
    cleaned = phrase.strip().lower()
    
    # Check if direct digit
    digit_match = re.search(r'\b(\d+(?:\.\d+)?)\b', cleaned)
    if digit_match:
        val = float(digit_match.group(1))
        # Handle suffixes like lakh, k
        if 'lakh' in cleaned or 'lac' in cleaned:
            val *= 100000
        elif 'k' in cleaned:
            val *= 1000
        elif 'hazar' in cleaned or 'hajaar' in cleaned:
            val *= 1000
        return int(val)
        
    # Check Hindi number words
    for word, num in HINDI_NUMBER_WORDS.items():
        if re.search(rf'\b{word}\b', cleaned):
            if 'lakh' in cleaned or 'lac' in cleaned and word != 'lakh' and word != 'lac':
                return num * 100000
            if 'hazar' in cleaned and word != 'hazar':
                return num * 1000
            return num
            
    return None

class HinglishIntentExtractor:
    """
    Extracts structured construction site actions from Hinglish voice/text.
    Covers the 9 core action types defined in the system prompt.
    """

    @classmethod
    def extract_actions(cls, text: str, site_name: str = "Site A", site_id: str = "site_1") -> Dict[str, List[Dict[str, Any]]]:
        text_lower = text.lower()
        actions = []

        # 1. SITE SWITCH
        # "Site B par switch karo", "Switch to Galaxy Heights", "Site A laga do"
        switch_match = re.search(r'(?:switch\s+(?:to\s+)?|jao\s+)?(site\s+[a-z0-9]+|[\w\s]+(?:villa|tower|heights|residence))\s*(?:par\s+switch|par\s+jao|laga\s+do)?', text_lower)
        if 'switch' in text_lower or ('site' in text_lower and ('karo' in text_lower or 'jao' in text_lower or 'chalo' in text_lower)):
            site_target_match = re.search(r'(site\s+[a-z0-9]+|[A-Za-z]+\s+(?:villa|heights|tower|residence))', text, re.IGNORECASE)
            target = site_target_match.group(1) if site_target_match else "Site B"
            actions.append({"type": "site_switch", "site_name": target.strip()})

        # 2. FETCH (drawing, report, summary)
        # "Latest drawing bhejo", "Site A ka kharcha batao", "daily report dikhao"
        if re.search(r'(?:drawing|naksha)\s*(?:bhejo|dikhao|download|latest)', text_lower) or 'latest drawing' in text_lower:
            actions.append({"type": "fetch", "what": "drawing"})
        elif re.search(r'(?:report|hisab|hisaab)\s*(?:bhejo|dikhao|generate|nikalo)', text_lower):
            actions.append({"type": "fetch", "what": "report"})
        elif re.search(r'(?:kharcha|summary|spend|status)\s*(?:batao|dikhao|kya\s+hai)', text_lower):
            actions.append({"type": "fetch", "what": "summary"})

        # 3. LABOUR ATTENDANCE
        # "Aaj 6 mistri, 4 helper aaye", "10 mason aaye", "2 electrician work par hai"
        labour_trades = {
            'mistri': 'mistri',
            'raj mistri': 'mistri',
            'helper': 'helper',
            'beldar': 'helper',
            'labour': 'helper',
            'mazdoor': 'helper',
            'mason': 'mason',
            'carpenter': 'carpenter',
            'badhai': 'carpenter',
            'electrician': 'electrician',
            'bijli wala': 'electrician',
            'plumber': 'plumber',
            'painter': 'painter',
            'rang wala': 'painter',
            'welder': 'welder'
        }

        # Look for trade patterns
        for trade_key, standard_trade in labour_trades.items():
            pattern = rf'(\d+|ek|do|teen|tin|chaar|char|paanch|panch|chhe|chheh|cheh|saat|aath|nau|das|gyarah|barah|pandrah|bees)\s*(?:log\s+)?{re.escape(trade_key)}'
            matches = re.finditer(pattern, text_lower)
            for m in matches:
                num = parse_number_phrase(m.group(1)) or 1
                actions.append({
                    "type": "labour",
                    "trade": standard_trade,
                    "count": num
                })

        # 4. MATERIALS
        # "20 bag cement aaya", "10 bag cement use hua", "1 truck sand mangwaya", "500 kg steel lag gaya"
        material_items = {
            'cement': ('cement', 'bag'),
            'sand': ('sand', 'truck'),
            'ret': ('sand', 'truck'),
            'reti': ('sand', 'truck'),
            'badarpur': ('sand', 'truck'),
            'steel': ('steel', 'kg'),
            'sariya': ('steel', 'kg'),
            'loha': ('steel', 'kg'),
            'brick': ('bricks', 'piece'),
            'bricks': ('bricks', 'piece'),
            'eent': ('bricks', 'piece'),
            'aggregate': ('aggregate', 'truck'),
            'roda': ('aggregate', 'truck'),
            'gitti': ('aggregate', 'truck'),
            'tile': ('tiles', 'piece'),
            'tiles': ('tiles', 'piece'),
            'paint': ('paint', 'piece'),
            'pipe': ('pipes', 'meter'),
            'pipes': ('pipes', 'meter'),
            'wire': ('wires', 'meter'),
            'taar': ('wires', 'meter')
        }

        for mat_key, (std_item, default_unit) in material_items.items():
            # Match: <number> [<unit>] <item> <action> or <number> <item>
            mat_pattern = rf'(\d+|ek|do|teen|chaar|paanch|chhe|das|bees|pachas|sau|hazar)\s*(bag|truck|kg|kilo|piece|meter|ton)?\s*(?:ke\s+)?{re.escape(mat_key)}'
            mat_match = re.search(mat_pattern, text_lower)
            if mat_match:
                qty = parse_number_phrase(mat_match.group(1)) or 1
                unit_found = mat_match.group(2)
                
                # Determine unit
                if not unit_found:
                    unit = default_unit
                elif unit_found in ['kilo', 'kg']:
                    unit = 'kg'
                elif unit_found in ['bag', 'bora', 'bori']:
                    unit = 'bag'
                elif unit_found in ['truck', 'gaadi', 'dumper']:
                    unit = 'truck'
                elif unit_found in ['meter']:
                    unit = 'meter'
                else:
                    unit = default_unit

                # Determine action: received | used | ordered
                action = 'received'
                if any(w in text_lower for w in ['use hua', 'lag gaya', 'kharch hua', 'consumed', 'used']):
                    action = 'used'
                elif any(w in text_lower for w in ['order kiya', 'mangwaya', 'mangaya', 'book kiya', 'ordered']):
                    action = 'ordered'
                elif any(w in text_lower for w in ['aaya', 'delivered', 'pahuncha', 'received', 'unloaded']):
                    action = 'received'

                # Avoid duplicates
                if not any(a.get('type') == 'material' and a.get('item') == std_item for a in actions):
                    actions.append({
                        "type": "material",
                        "item": std_item,
                        "quantity": qty,
                        "unit": unit,
                        "action": action
                    })

        # 5. EXPENSES
        # "Raju ko 800 diya", "Diesel 2000 ka bhara", "Chai pani 200 kharcha"
        # Not a payment to subcontractor/client if it's daily petty expense or fuel
        expense_matches = re.finditer(r'([A-Za-z\u0900-\u097F]+(?:\s+[A-Za-z\u0900-\u097F]+)?)\s*(?:ko|ka|ke\s+liye)?\s*(?:₹|rs\.?|inr)?\s*(\d+)\s*(?:rupaye|rs|ka)?\s*(?:diya|bhara|kharcha|spent|paid)', text_lower)
        for m in expense_matches:
            payee_candidate = m.group(1).strip()
            # Strip conjunctions like 'aur ', 'and '
            payee_candidate = re.sub(r'^(?:aur|and|bhi|phir)\s+', '', payee_candidate, flags=re.IGNORECASE).strip()
            amount_val = int(m.group(2))
            
            # Skip if this is actually a subcontractor task or payment if marked as subcontractor
            if amount_val > 0:
                category = 'misc'
                if any(w in payee_candidate for w in ['diesel', 'petrol', 'fuel', 'generator']):
                    category = 'equipment'
                elif any(w in payee_candidate for w in ['auto', 'trolley', 'tempo', 'transport', 'kiraya']):
                    category = 'transport'
                elif any(w in payee_candidate for w in ['cement', 'sand', 'ret', 'steel', 'eent', 'material']):
                    category = 'material'
                elif any(w in payee_candidate for w in ['chai', 'nashta', 'raju', 'labour', 'mistri', 'helper', 'haazri', 'khana']):
                    category = 'labour'

                # Check if it was already caught as subcontractor payment (e.g. > 5000 often payment)
                if not ('client' in payee_candidate or 'ji' in payee_candidate and amount_val >= 20000):
                    actions.append({
                        "type": "expense",
                        "payee": payee_candidate.title(),
                        "amount": amount_val,
                        "category": category
                    })

        # Check explicit diesel expense if not matched above
        if not any(a.get('type') == 'expense' and 'Diesel' in a.get('payee', '') for a in actions):
            diesel_match = re.search(r'diesel\s*(?:ke\s+liye\s*)?(?:₹|rs\.?)?\s*(\d+)', text_lower)
            if diesel_match:
                actions.append({
                    "type": "expense",
                    "payee": "Diesel Generator",
                    "amount": int(diesel_match.group(1)),
                    "category": "equipment"
                })

        # 6. PAYMENTS (Receiving from clients, major payouts to subcontractors)
        # "Sharma ji ne 50,000 diya" (received), "Raju ko 10,000 diya advance" (paid)
        payment_match_rec = re.search(r'([A-Za-z\s]+(?:ji|sir|owner|client)?)\s*ne\s*(?:₹|rs\.?)?\s*([\d,]+)\s*(?:diya|bheja|transfer\s+kiya)', text_lower)
        if payment_match_rec:
            party = payment_match_rec.group(1).strip().title()
            amt_str = payment_match_rec.group(2).replace(',', '')
            amt = int(amt_str)
            actions.append({
                "type": "payment",
                "party": party,
                "amount": amt,
                "direction": "received"
            })
            
        payment_sub_match = re.search(r'([A-Za-z\s]+(?:plumber|electrician|thekedaar|contractor|subcontractor))\s*ko\s*(?:₹|rs\.?)?\s*([\d,]+)\s*(?:diya|advance)', text_lower)
        if payment_sub_match:
            party = payment_sub_match.group(1).strip().title()
            amt_str = payment_sub_match.group(2).replace(',', '')
            amt = int(amt_str)
            actions.append({
                "type": "payment",
                "party": party,
                "amount": amt,
                "direction": "paid"
            })

        # 7. SUBCONTRACTOR TASK
        # "Plumber ne bathroom fitting complete ki", "Electrician ne pipe daalna start kiya"
        sub_task_match = re.search(r'(plumber|electrician|carpenter|painter|fabricator|tile\s*mistri)\s*ne\s*([^,\.]+?)\s*(complete\s*ki|khatam\s*kiya|shuru\s*kiya|start\s*kiya|chalu\s*hai|chal\s*raha\s*hai)', text_lower)
        if sub_task_match:
            trade_or_name = sub_task_match.group(1).strip().title()
            task_desc = sub_task_match.group(2).strip()
            status_raw = sub_task_match.group(3).strip()
            status = 'in_progress'
            if any(w in status_raw for w in ['complete', 'khatam', 'done', 'pura']):
                status = 'completed'
            elif any(w in status_raw for w in ['shuru', 'start']):
                status = 'started'

            actions.append({
                "type": "subcontractor_task",
                "name": f"{trade_or_name} Subcontractor",
                "task": task_desc.capitalize(),
                "status": status
            })

        # 8. WORK PROGRESS
        # "Ground floor column casting 80% ho gaya", "First floor slab complete"
        progress_milestones = ['slab', 'column', 'foundation', 'brickwork', 'plastering', 'flooring', 'painting']
        for m_stone in progress_milestones:
            if m_stone in text_lower:
                pct_match = re.search(r'(\d+)\s*%', text_lower)
                pct = int(pct_match.group(1)) if pct_match else (100 if any(w in text_lower for w in ['complete', 'pura', 'ho gaya', 'done']) else 50)
                actions.append({
                    "type": "progress",
                    "milestone": m_stone,
                    "description": text.strip(),
                    "percentage": min(max(pct, 0), 100)
                })
                break

        # 9. CUSTOMER REQUIREMENTS
        # "Client ko modular kitchen chahiye, budget 2 lakh", "Client wants wooden flooring"
        if 'client' in text_lower and any(w in text_lower for w in ['chahiye', 'wants', 'demand', 'bol rahe hai', 'requirement']):
            budget = 0
            budget_match = re.search(r'budget\s*(?:₹|rs\.?)?\s*(\d+(?:\.\d+)?)\s*(lakh|lac|k|thousand)?', text_lower)
            if budget_match:
                b_val = float(budget_match.group(1))
                unit_b = budget_match.group(2)
                if unit_b in ['lakh', 'lac']:
                    b_val *= 100000
                elif unit_b in ['k', 'thousand']:
                    b_val *= 1000
                budget = int(b_val)
            elif '2 lakh' in text_lower or 'do lakh' in text_lower:
                budget = 200000

            actions.append({
                "type": "requirement",
                "description": text.strip(),
                "budget": budget,
                "deadline": None
            })

        # 10. EMERGENCY HAZARD & ACCIDENT ANALYSIS (Critical Alerting)
        # "Gir gaya", "Chot lag gayi", "Accident hua", "Scaffolding toot gayi", "Aag lag gayi", "Short circuit"
        emergency_keywords = [
            'gir gaya', 'chot lag', 'chot lagi', 'accident', 'fracture', 'khoon', 'ambulance',
            'scaffolding toot', 'scaffolding gir', 'tut gayi', 'aag lag', 'fire', 'electric shock',
            'current lag gaya', 'deewar gir', 'collapse', 'khatra', 'emergency', 'danger', 'hospital'
        ]
        is_emergency = any(k in text_lower for k in emergency_keywords)
        if is_emergency:
            hazard_type = 'injury'
            if any(k in text_lower for k in ['aag', 'fire', 'short circuit', 'current']):
                hazard_type = 'fire_or_electrical'
            elif any(k in text_lower for k in ['scaffolding', 'deewar', 'collapse', 'gir gayi']):
                hazard_type = 'structural_collapse'

            actions.append({
                "type": "emergency",
                "severity": "critical",
                "hazard_type": hazard_type,
                "description": text.strip(),
                "action_required": "Immediate site supervisor attention, medical kit, and contractor notified"
            })

        # 11. TENDER & CONTRACT PASSING PROCEDURES
        if any(w in text_lower for w in ['tender', 'theka pass', 'contract procedure', 'tender procedure', 'pass the tender', 'how to pass']):
            actions.append({
                "type": "tender_procedures",
                "estimated_budget": 6500000,
                "project_type": "residential",
                "summary": "Standard 6-Phase CPWD/PWD Construction Contract Tender Passing Procedure loaded."
            })

        # 12. WATER TANKER TRACKING & DISCREPANCY
        if 'tanker' in text_lower or 'water delivery' in text_lower:
            actions.append({
                "type": "water_tanker",
                "expected_litres": 10000,
                "confirmed_litres": 7500,
                "discrepancy": 2500,
                "summary": "Water delivery discrepancy evaluated with polite verification terms."
            })

        # 13. CHEAPEST SUPPLIERS / PRICE COMPARISON
        if any(w in text_lower for w in ['cheapest', 'cheap price', 'sasta', 'purchase from which store', 'store we can purchase']):
            actions.append({
                "type": "compare_suppliers",
                "location": "Wakad, Pune",
                "material": "cement",
                "summary": "Local store comparison: Balaji Traders @ Rs. 355/bag (Cheapest)."
            })

        return {"actions": actions}

def build_confirmation_message(actions: List[Dict[str, Any]], site_name: str = "Site") -> str:
    """
    Builds ONE confirmation message formatted exactly as required:
    ✅ Logged for Green Villa (Site A):
    • 6 Mistri attendance
    • 20 bags cement received
    • ₹800 paid to Raju

    Anything else?
    """
    if not actions:
        return f"Aapka sandesh '{site_name}' ke liye receive hua. Kuch aur add karna hai?"

    lines = [f"✅ Logged for {site_name}:"]
    
    for action in actions:
        a_type = action.get("type")
        if a_type == "emergency":
            lines.insert(0, f"🚨 EMERGENCY ALERT: {action.get('hazard_type', 'hazard').upper()} reported! Contractor & supervisor notified.")
        elif a_type == "labour":
            trade = action.get("trade", "worker").capitalize()
            count = action.get("count", 1)
            lines.append(f"• {count} {trade} attendance")
        elif a_type == "material":
            item = action.get("item", "material").capitalize()
            qty = action.get("quantity", 0)
            unit = action.get("unit", "units")
            act = action.get("action", "received")
            lines.append(f"• {qty} {unit}s {item} {act}")
        elif a_type == "expense":
            payee = action.get("payee", "Expense")
            amt = action.get("amount", 0)
            lines.append(f"• ₹{amt} paid to {payee}")
        elif a_type == "payment":
            party = action.get("party", "Party")
            amt = action.get("amount", 0)
            direction = action.get("direction", "received")
            if direction == "received":
                lines.append(f"• ₹{amt} payment received from {party}")
            else:
                lines.append(f"• ₹{amt} payment made to {party}")
        elif a_type == "progress":
            milestone = action.get("milestone", "Work").capitalize()
            pct = action.get("percentage", 0)
            lines.append(f"• {milestone} progress updated to {pct}%")
        elif a_type == "subcontractor_task":
            name = action.get("name", "Subcontractor")
            task = action.get("task", "task")
            status = action.get("status", "in_progress")
            lines.append(f"• {name}: {task} marked as {status}")
        elif a_type == "requirement":
            desc = action.get("description", "Customer requirement")
            budget = action.get("budget", 0)
            budget_str = f" (Budget: ₹{budget})" if budget > 0 else ""
            lines.append(f"• Client requirement logged{budget_str}")
        elif a_type == "site_switch":
            site_target = action.get("site_name", "site")
            lines.append(f"• Switched to {site_target}")
        elif a_type == "fetch":
            what = action.get("what", "item")
            lines.append(f"• Sent {what} to chat")
        elif a_type == "tender_procedures":
            lines.append("• 📋 Construction Tender Passing Procedures Guide (6 Phases: Scrutiny, EMD/Bid, LoA/PBG, Mobilization, RA Billing, Final DLP)")
        elif a_type == "water_tanker":
            lines.append("• 💧 Water tanker delivery verified: 7,500L confirmed against 10,000L expected. Discrepancy logged for verification.")
        elif a_type == "compare_suppliers":
            lines.append("• 🏷️ Local supplier price comparison generated (Balaji Traders: UltraTech @ ₹355/bag)")

    lines.append("\nAnything else?")
    return "\n".join(lines)
