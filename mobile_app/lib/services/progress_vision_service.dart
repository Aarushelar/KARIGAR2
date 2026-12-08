class ProgressVisionAnalysisResult {
  final String activityObserved;
  final int progressEstimatePercent;
  final List<String> visibleMaterials;
  final List<String> qualityNotes;
  final List<String> safetyObservations;
  final String comparisonWithPrevious;
  final bool isAiGeneratedConcept;
  final String summary;

  ProgressVisionAnalysisResult({
    required this.activityObserved,
    required this.progressEstimatePercent,
    required this.visibleMaterials,
    required this.qualityNotes,
    required this.safetyObservations,
    required this.comparisonWithPrevious,
    this.isAiGeneratedConcept = false,
    required this.summary,
  });
}

class ProgressVisionService {
  static final ProgressVisionService instance = ProgressVisionService._init();
  ProgressVisionService._init();

  /// Multimodal Construction Computer Vision Inspector
  Future<ProgressVisionAnalysisResult> analyzeSiteProgressImage({
    required String photoUrlOrPath,
    String? supervisorPrompt,
    int? currentStagePercentage,
  }) async {
    // Inference simulation (400ms)
    await Future.delayed(const Duration(milliseconds: 400));

    final prompt = supervisorPrompt?.toLowerCase() ?? '';
    final isConceptRequest = prompt.contains('generate') || prompt.contains('concept') || prompt.contains('render') || prompt.contains('design');

    if (isConceptRequest) {
      return ProgressVisionAnalysisResult(
        activityObserved: 'Architectural Concept Visual Rendering',
        progressEstimatePercent: 0,
        visibleMaterials: ['Rendered glass facade', 'Engineered wood paneling', 'Textured exterior paint'],
        qualityNotes: ['Concept preview for client design alignment.'],
        safetyObservations: ['N/A - Architectural rendering concept.'],
        comparisonWithPrevious: 'Pre-construction visual mock-up.',
        isAiGeneratedConcept: true,
        summary: '⚠️ [AI-GENERATED CONCEPT]: Visual rendering produced for design reference. Never treat generated images as real construction progress evidence.',
      );
    }

    if (prompt.contains('slab') || photoUrlOrPath.toLowerCase().contains('slab')) {
      final newPercent = (currentStagePercentage ?? 40) + 15;
      return ProgressVisionAnalysisResult(
        activityObserved: 'RCC 1st Floor Slab Casting & Shuttering Leveling',
        progressEstimatePercent: newPercent > 100 ? 100 : newPercent,
        visibleMaterials: ['12mm & 16mm Fe550 TMT Rebar Mesh', 'M25 Concrete Mix', 'Waterproof Plywood Shuttering Plates', '20mm Concrete Cover Blocks'],
        qualityNotes: [
          'Cover block spacing verified at ~1.0m intervals.',
          'Shuttering prop verticality checked with plumb bob.',
          'No initial slurry leakage visible at plate joints.',
        ],
        safetyObservations: [
          'Perimeter safety guard rails installed around slab edge.',
          'Workers equipped with safety helmets and gumboots.',
        ],
        comparisonWithPrevious: 'Advancement observed: Rebar tie completed since previous update; ready for full concrete pour.',
        isAiGeneratedConcept: false,
        summary: 'Observed active RCC slab casting. Rebar mesh and shuttering verified. Progress estimated at ~$newPercent% with quality standards in compliance.',
      );
    }

    if (prompt.contains('brick') || photoUrlOrPath.toLowerCase().contains('brick')) {
      return ProgressVisionAnalysisResult(
        activityObserved: 'Red Clay Brick Masonry & Lintel Casting',
        progressEstimatePercent: 65,
        visibleMaterials: ['Standard 9" Red Clay Bricks', '1:6 Cement-Sand Mortar', 'RCC Precast Lintel Beam'],
        qualityNotes: [
          'Horizontal mortar joint uniform at 10-12mm thickness.',
          'Toothing provided at column-wall junctions for bond strength.',
        ],
        safetyObservations: ['Scaffolding platforms secured with toe boards.'],
        comparisonWithPrevious: 'Wall height raised from sill level (3ft) to lintel level (7ft).',
        isAiGeneratedConcept: false,
        summary: 'Brick masonry progression verified up to lintel level. Course alignment and bond joints meet IS specifications.',
      );
    }

    // Default: Column reinforcement
    return ProgressVisionAnalysisResult(
      activityObserved: 'Column Steel Reinforcement & Starter Casting',
      progressEstimatePercent: 75,
      visibleMaterials: ['16mm Main Column Bars', '8mm Lateral Ties / Stirrups', 'Concrete Spacer Blocks'],
      qualityNotes: [
        'Stirrup hook bends confirmed at 135-degree seismic standard.',
        'Lap length meets 50d structural requirement.',
      ],
      safetyObservations: ['Rebar caps installed on exposed vertical dowels.'],
      comparisonWithPrevious: 'Ties fully bound; shuttering boxes positioned.',
      isAiGeneratedConcept: false,
      summary: 'Column steel framework inspected. Lateral stirrup spacing and tie tightness confirmed according to structural drawing v2.',
    );
  }
}

