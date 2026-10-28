import '../models/app_models.dart';

class ProjectPhasePlan {
  final int phaseNumber;
  final String title;
  final int startDay;
  final int endDay;
  final double budgetAllocation;
  final double budgetAmount;
  final String labourRequirements;
  final String materialsChecklist;
  final String milestoneKey;
  final String status; // completed, in_progress, upcoming

  ProjectPhasePlan({
    required this.phaseNumber,
    required this.title,
    required this.startDay,
    required this.endDay,
    required this.budgetAllocation,
    required this.budgetAmount,
    required this.labourRequirements,
    required this.materialsChecklist,
    required this.milestoneKey,
    required this.status,
  });

  int get durationDays => (endDay - startDay) + 1;
}

class AiProjectSchedule {
  final String siteId;
  final String siteName;
  final double totalBudget;
  final int totalEstimatedDays;
  final List<ProjectPhasePlan> phases;
  final String generatedAt;

  AiProjectSchedule({
    required this.siteId,
    required this.siteName,
    required this.totalBudget,
    required this.totalEstimatedDays,
    required this.phases,
    required this.generatedAt,
  });
}

class AiPlannerService {
  static final AiPlannerService instance = AiPlannerService._init();
  AiPlannerService._init();

  /// Generates structured construction schedule, work days, and budget distribution
  AiProjectSchedule generatePlanForSite(SiteModel site) {
    final budget = site.budget > 0 ? site.budget : 4500000.0;
    final currentProgress = site.progressPercentage;

    List<ProjectPhasePlan> phases = [
      ProjectPhasePlan(
        phaseNumber: 1,
        title: 'Site Clearing, Layout & Foundation Excavation',
        startDay: 1,
        endDay: 15,
        budgetAllocation: 0.08,
        budgetAmount: budget * 0.08,
        labourRequirements: '8 Beldar/Helpers + 1 Surveyor + Excavator Operator',
        materialsChecklist: 'Lime powder, marking strings, anti-termite chemical, gravel soling',
        milestoneKey: 'foundation',
        status: currentProgress >= 20 ? 'completed' : (currentProgress > 0 ? 'in_progress' : 'upcoming'),
      ),
      ProjectPhasePlan(
        phaseNumber: 2,
        title: 'RCC Footing, Column Starter & Plinth Beam Casting',
        startDay: 16,
        endDay: 40,
        budgetAllocation: 0.22,
        budgetAmount: budget * 0.22,
        labourRequirements: '6 Mistri/Masons + 10 Helpers + 2 Bar Benders',
        materialsChecklist: '12mm & 16mm Fe550 Steel, OPC 53 Cement (250 bags), 20mm Aggregates, Sand',
        milestoneKey: 'column',
        status: currentProgress >= 45 ? 'completed' : (currentProgress >= 20 ? 'in_progress' : 'upcoming'),
      ),
      ProjectPhasePlan(
        phaseNumber: 3,
        title: 'Ground Floor Columns & 1st Floor Slab Casting',
        startDay: 41,
        endDay: 75,
        budgetAllocation: 0.26,
        budgetAmount: budget * 0.26,
        labourRequirements: '8 Mistri + 12 Helpers + Shuttering Carpenters',
        materialsChecklist: 'M25 Ready Mix Concrete / Site Mix, Shuttering Plates, Props, Cover blocks, Admixtures',
        milestoneKey: 'slab',
        status: currentProgress >= 65 ? 'completed' : (currentProgress >= 45 ? 'in_progress' : 'upcoming'),
      ),
      ProjectPhasePlan(
        phaseNumber: 4,
        title: 'Brick Masonry, Lintel Beams & Internal/External Plaster',
        startDay: 76,
        endDay: 105,
        budgetAllocation: 0.18,
        budgetAmount: budget * 0.18,
        labourRequirements: '6 Skilled Masons + 8 Helpers + Scaffolding Riggers',
        materialsChecklist: 'Class A Red Bricks (35,000 pcs), River Sand (3 trucks), PPC Cement (180 bags), Chicken wire mesh',
        milestoneKey: 'brickwork',
        status: currentProgress >= 80 ? 'completed' : (currentProgress >= 65 ? 'in_progress' : 'upcoming'),
      ),
      ProjectPhasePlan(
        phaseNumber: 5,
        title: 'Electrical Conduiting, Plumbing Lines & HVAC Piping',
        startDay: 106,
        endDay: 125,
        budgetAllocation: 0.12,
        budgetAmount: budget * 0.12,
        labourRequirements: '2 Licensed Electricians + 2 Plumbers + 4 Helpers',
        materialsChecklist: 'CPVC & UPVC Pipes, Concealed electrical switch boxes, FRLS copper wires, Conduit pipes',
        milestoneKey: 'plastering',
        status: currentProgress >= 90 ? 'completed' : (currentProgress >= 80 ? 'in_progress' : 'upcoming'),
      ),
      ProjectPhasePlan(
        phaseNumber: 6,
        title: 'Vitrified Flooring, Wall Putty, Primer & Final Painting',
        startDay: 126,
        endDay: 150,
        budgetAllocation: 0.14,
        budgetAmount: budget * 0.14,
        labourRequirements: '4 Tile Mistri + 4 Putty/Painters + 2 Helpers',
        materialsChecklist: 'Vitrified 4x2 Tiles, Tile Adhesive, Acrylic Wall Putty, Primer, Emulsion Paint, Teakwood door frames',
        milestoneKey: 'painting',
        status: currentProgress >= 100 ? 'completed' : (currentProgress >= 90 ? 'in_progress' : 'upcoming'),
      ),
    ];

    return AiProjectSchedule(
      siteId: site.id,
      siteName: site.name,
      totalBudget: budget,
      totalEstimatedDays: 150,
      phases: phases,
      generatedAt: DateTime.now().toIso8601String().split('T')[0],
    );
  }
}
