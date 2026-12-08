import '../models/app_models.dart';

class ContractTenderService {
  static final ContractTenderService instance = ContractTenderService._init();
  ContractTenderService._init();

  /// Returns the complete 6-Stage Standard Construction Tender Passing Procedure Guide
  ConstructionTenderGuideModel getStandardTenderGuide({
    String projectType = 'residential',
    double estimatedBudget = 6500000.0,
    String location = 'Wakad, Pune',
  }) {
    final emd = estimatedBudget * 0.02; // 2% EMD
    final pbg = estimatedBudget * 0.05; // 5% Performance Security / PBG

    final steps = [
      TenderProcedureStepModel(
        stepNumber: 1,
        title: 'Tender Scrutiny & BOQ Rate Analysis',
        phase: 'Pre-Bidding',
        description: 'Analyze Notice Inviting Tender (NIT), inspect site conditions, verify Bill of Quantities (BOQ), and compute realistic market item rates with 10-15% contractor profit.',
        requiredDocuments: [
          'Valid GST Registration & PAN Card',
          'Contractor Class Registration Certificate (Class IV / III for up to ₹1.5 Cr)',
          'Bank Solvency Certificate (minimum 40% of estimated value)',
          'Past 3 years Audited Balance Sheets & IT Returns (ITR-V)',
          'Similar work completion certificate (at least 1 work of 80% value or 2 of 50%)',
        ],
        keyActionItems: [
          'Calculate current material prices (Cement ₹355, Steel ₹62.50/kg, Sand ₹1450/ton)',
          'Factor in 18% GST and 1% Labour Cess in the rate analysis',
          'Avoid unviable underbidding (-20% or lower) to prevent liquidity collapse during execution',
        ],
        tipsToPass: 'Win strategy: Submit balanced rates. Ensure past work completion certificates match the exact BOQ nature (e.g. RCC multi-storey experience for residential building).',
        isCompleted: true,
      ),
      TenderProcedureStepModel(
        stepNumber: 2,
        title: 'Bid Submission & EMD Clearance',
        phase: 'Bidding',
        description: 'Prepare Two-Cover system: Cover 1 (Technical Bid with credentials & EMD) and Cover 2 (Financial Bid with percentage or item rates). Submit on e-Tender portal before deadline.',
        requiredDocuments: [
          'EMD Payment Receipt / Bank Guarantee (₹${(emd).toStringAsFixed(0)})',
          'Non-Blacklisting Affidavit on ₹100 Stamp Paper (Notarized)',
          'EPF & ESIC Registration with up-to-date challans',
          'List of technical staff (Civil Engineer + Supervisor) & machinery owned/leased',
        ],
        keyActionItems: [
          'Pay Tender Document Fee (Non-refundable) and EMD online',
          'Digitally sign (Class 3 DSC) all uploaded PDF credential sheets',
          'Attend Pre-Bid Meeting to seek clarifications on ambiguous tender clauses',
        ],
        tipsToPass: 'Ensure all scanned documents are clean 200 DPI PDFs. 70% of tender rejections occur due to minor technical paperwork mistakes in Cover 1.',
        isCompleted: true,
      ),
      TenderProcedureStepModel(
        stepNumber: 3,
        title: 'Tender Award & Contract Agreement (LoA)',
        phase: 'Award',
        description: 'Upon qualifying L1 (Lowest Responsive Bidder), receive Letter of Acceptance (LoA) / Letter of Intent (LoI). Submit Performance Bank Guarantee (PBG) and sign formal Contract Agreement.',
        requiredDocuments: [
          'Letter of Acceptance (LoA) copy',
          'Performance Security Deposit (PBG 5% = ₹${(pbg).toStringAsFixed(0)})',
          'Formal Contract Agreement on ₹500 Stamp Paper',
          'Labour License under Contract Labour Act (for >20 workers)',
          'Contractor All-Risk (CAR) Insurance Policy',
        ],
        keyActionItems: [
          'Submit 5% Performance Security within 15-21 days of LoA',
          'Execute formal agreement with the client/authority',
          'Obtain official Work Order mentioning contract start date & completion period',
        ],
        tipsToPass: 'Do not start physical construction before receiving the formal signed Work Order and site possession certificate.',
        isCompleted: false,
      ),
      TenderProcedureStepModel(
        stepNumber: 4,
        title: 'Pre-Construction Mobilization & Site Possession',
        phase: 'Mobilization',
        description: 'Take physical possession of site, mark baseline centerlines, erect safety fencing, setup 100m Karigar GPS Geofence for worker attendance, and install temporary water/power.',
        requiredDocuments: [
          'Site Handover Possession Memo signed by Client & Contractor',
          'Bar Chart / Critical Path Method (CPM) Construction Schedule',
          'Initial Site Benchmark & Survey Leveling Sheet',
          'Source approval certificates for cement, steel, sand, and water',
        ],
        keyActionItems: [
          'Setup water supply & site storage godown with lock',
          'Register assigned workers on Karigar AI app for automatic GPS geofencing attendance',
          'Submit mix design report (M25 grade concrete) from NABL accredited lab',
        ],
        tipsToPass: 'Establish the exact site benchmark with client engineer on Day 1 to avoid elevation disputes during foundation excavation.',
        isCompleted: false,
      ),
      TenderProcedureStepModel(
        stepNumber: 5,
        title: 'Milestone Execution, Quality Tests & RA Billing',
        phase: 'Execution & Billing',
        description: 'Execute construction milestones according to approved drawings. Record joint measurements in Measurement Book (MB) and submit monthly Running Account (RA) Bills.',
        requiredDocuments: [
          'Joint Measurement Sheets signed by Contractor & Client Engineer',
          'Running Account (RA) Bill Invoice with GST breakup',
          'Mandatory Quality Test Register (Concrete Cube 7/28 day compressive test, Steel tensile test)',
          'Monthly Labour Attendance & Wage Payment proof (from Karigar AI)',
          'Challan receipts and Material Reconciliation log (cement consumption vs theoretical)',
        ],
        keyActionItems: [
          'Record measurements before concealing (e.g. rebar before concrete casting)',
          'Deduct 5% retention money (security deposit deduction from each RA bill)',
          'Track material delivery invoices via Karigar AI Bill OCR to prevent billing audit queries',
        ],
        tipsToPass: 'Never miss joint signatures on Measurement Sheets before pouring concrete. Regular RA billing ensures steady project cash flow.',
        isCompleted: false,
      ),
      TenderProcedureStepModel(
        stepNumber: 6,
        title: 'Completion, Final Bill & Security Deposit Release',
        phase: 'Handover & Clearance',
        description: 'Complete all BOQ items, rectify punch list items, obtain Virtual Completion Certificate, submit Final Bill, and initiate the Defect Liability Period (DLP).',
        requiredDocuments: [
          'Work Completion Certificate issued by Chief Engineer / Client',
          'As-Built Architectural & MEP Drawings',
          'Final Measurement Bill with zero claim certificate',
          'No Due Certificate from Labour Officer & Subcontractors',
          'Formal Application for EMD & Retention Security Deposit Refund',
        ],
        keyActionItems: [
          'Handover site keys and test commissioning reports to client',
          'Receive payment for Final Bill (including price escalation if contract permits)',
          '50% Security Deposit released immediately on completion; balance 50% released after 12-month Defect Liability Period (DLP)',
        ],
        tipsToPass: 'Perform joint inspection 15 days before target completion. Fixing minor hairline cracks or paint touchups beforehand speeds up final bill signoff.',
        isCompleted: false,
      ),
    ];

    return ConstructionTenderGuideModel(
      tenderTitle: 'Residential / Commercial Construction Contract Guidelines',
      authority: 'Standard Indian Construction Tender (CPWD / PWD / Private)',
      estimatedCost: estimatedBudget,
      emdAmount: emd,
      securityDeposit: pbg,
      submissionDeadline: 'Standard 21-day bidding cycle',
      steps: steps,
      overallPassingStrategy: 'To pass construction tenders consistently: (1) Maintain updated credentials and Class contractor license; (2) Avoid aggressive negative bids that cause cash-flow halt; (3) Keep digitized material challans and automated labour records on Karigar AI to pass engineer audits without deductions.',
    );
  }

  /// Plain-text conversational summary for chat output
  String formatTenderGuideForChat({String? query, double budget = 6500000.0}) {
    final guide = getStandardTenderGuide(estimatedBudget: budget);

    final sb = StringBuffer();
    sb.writeln('📋 **CONSTRUCTION CONTRACT & TENDER PASSING PROCEDURES GUIDE**');
    sb.writeln('💰 **Contract Value:** ₹${(guide.estimatedCost / 100000).toStringAsFixed(1)} Lakhs | **EMD:** ₹${(guide.emdAmount / 1000).toStringAsFixed(0)}k (2%) | **Security Deposit (PBG):** ₹${(guide.securityDeposit / 1000).toStringAsFixed(0)}k (5%)\n');
    sb.writeln('To successfully pass and execute this construction tender without technical complications, follow these 6 structured stages:\n');

    for (final s in guide.steps) {
      sb.writeln('### Step ${s.stepNumber}: ${s.title} [${s.phase.toUpperCase()}]');
      sb.writeln('${s.description}');
      sb.writeln('📄 **Required Documents:** ${s.requiredDocuments.join(" • ")}');
      sb.writeln('🎯 **Key Action:** ${s.keyActionItems.first}');
      sb.writeln('💡 **Passing Tip:** ${s.tipsToPass}\n');
    }

    sb.writeln('🏆 **Summary Strategy:**');
    sb.writeln(guide.overallPassingStrategy);
    sb.writeln('\n*All contract phases and daily site records are automatically tracked inside your Karigar AI site dashboard without requiring technical staff.*');

    return sb.toString();
  }
}
