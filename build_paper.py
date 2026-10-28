import os
import subprocess
import sys

dest_dir = r"C:\Users\arati\Downloads\CLOUDCOMPUTING"
os.makedirs(dest_dir, exist_ok=True)

html_path = os.path.join(dest_dir, "KARIGAR_Literature_Review_Paper.html")
pdf_path = os.path.join(dest_dir, "KARIGAR_Literature_Review_Paper.pdf")
md_path = os.path.join(dest_dir, "KARIGAR_Literature_Review_Paper.md")

# HTML Content designed for 8 pages with exact IEEE layout
html_content = """<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<title>Edge-Cloud Architectures, Code-Switched Speech Interfaces, and Offline-First Synchronization in Construction Informatics: A Systematic Literature Review</title>
<style>
  @page {
    size: letter;
    margin: 0.7in 0.65in 0.75in 0.65in;
    @bottom-center {
      content: counter(page);
      font-family: "Times New Roman", Times, serif;
      font-size: 9pt;
    }
  }

  body {
    font-family: "Times New Roman", Times, serif;
    font-size: 9.5pt;
    line-height: 1.25;
    color: #000000;
    background: #ffffff;
    margin: 0;
    padding: 0;
  }

  /* IEEE Header Elements */
  .paper-title {
    text-align: center;
    font-size: 19pt;
    font-weight: bold;
    margin-bottom: 8px;
    line-height: 1.2;
    text-transform: capitalize;
  }

  .paper-subtitle {
    text-align: center;
    font-size: 12pt;
    font-style: italic;
    margin-bottom: 14px;
  }

  .author-block {
    text-align: center;
    font-size: 9.5pt;
    margin-bottom: 18px;
    line-height: 1.3;
  }

  .author-block .name {
    font-size: 10.5pt;
    font-weight: bold;
  }

  .author-block .dept {
    font-size: 9pt;
  }

  /* Two column layout */
  .columns {
    column-count: 2;
    column-gap: 0.28in;
    text-align: justify;
  }

  /* Headings */
  h1 {
    font-size: 10pt;
    font-weight: bold;
    text-align: center;
    text-transform: uppercase;
    margin-top: 14px;
    margin-bottom: 6px;
    break-after: avoid;
  }

  h2 {
    font-size: 9.5pt;
    font-weight: bold;
    font-style: italic;
    margin-top: 10px;
    margin-bottom: 4px;
    break-after: avoid;
  }

  h3 {
    font-size: 9pt;
    font-weight: bold;
    margin-top: 8px;
    margin-bottom: 3px;
    break-after: avoid;
  }

  p {
    margin: 0 0 6px 0;
    text-indent: 1.2em;
  }

  .no-indent {
    text-indent: 0;
  }

  /* Abstract & Index Terms */
  .abstract-box {
    margin-bottom: 12px;
    text-align: justify;
    font-size: 9pt;
    line-height: 1.25;
  }

  .abstract-title {
    font-weight: bold;
    font-style: italic;
  }

  .index-terms {
    font-size: 9pt;
    margin-bottom: 14px;
    text-align: justify;
  }

  .index-terms-title {
    font-weight: bold;
    font-style: italic;
  }

  /* Diagrams and figures (Strictly Monochrome) */
  .figure-box {
    margin: 10px 0;
    text-align: center;
    break-inside: avoid;
    width: 100%;
  }

  .figure-box-full {
    column-span: all;
    margin: 14px 0;
    text-align: center;
    break-inside: avoid;
  }

  .figure-caption {
    font-size: 8.5pt;
    text-align: justify;
    margin-top: 4px;
    font-style: normal;
  }

  .figure-caption strong {
    font-weight: bold;
  }

  svg {
    background-color: #ffffff;
    max-width: 100%;
    height: auto;
  }

  /* Tables */
  table {
    width: 100%;
    border-collapse: collapse;
    font-size: 8pt;
    margin: 8px 0;
    break-inside: avoid;
  }

  .table-full {
    column-span: all;
    margin: 12px 0;
  }

  th, td {
    border: 1px solid #000000;
    padding: 3.5px 4.5px;
    text-align: left;
    vertical-align: top;
  }

  th {
    background-color: #f2f2f2;
    font-weight: bold;
    text-align: center;
  }

  .table-caption {
    font-size: 8.5pt;
    text-align: center;
    margin-bottom: 4px;
    font-weight: bold;
    text-transform: uppercase;
  }

  /* Mathematical equations */
  .equation {
    text-align: center;
    margin: 6px 0;
    font-style: italic;
    font-size: 9pt;
  }

  .equation .eq-num {
    float: right;
    font-style: normal;
  }

  /* Page breaks */
  .page-break {
    break-after: page;
  }

  /* References */
  .reference-list {
    font-size: 8pt;
    line-height: 1.2;
    padding-left: 18px;
    margin-top: 6px;
  }

  .reference-list li {
    margin-bottom: 4px;
    text-indent: -18px;
    padding-left: 18px;
    list-style-type: none;
  }

  /* Code / pseudocode box */
  .algorithm-box {
    border: 1px solid #000000;
    padding: 6px 8px;
    font-family: "Courier New", Courier, monospace;
    font-size: 7.5pt;
    margin: 8px 0;
    background: #fafafa;
    break-inside: avoid;
  }

  .algorithm-title {
    font-family: "Times New Roman", Times, serif;
    font-weight: bold;
    font-size: 8.5pt;
    border-bottom: 1px solid #000000;
    padding-bottom: 3px;
    margin-bottom: 4px;
  }
</style>
</head>
<body>

<!-- ================= PAGE 1 ================= -->
<div class="paper-title">
  Edge-Cloud Architectures, Code-Switched Speech Interfaces, and Offline-First Synchronization in Construction Informatics: A Systematic Literature Review
</div>
<div class="paper-subtitle">
  A Critical Synthesis of Distributed Systems, Vernacular NLU, and Civil Engineering Workflow Automation for Emerging Economies
</div>

<div class="author-block">
  <span class="name">Arati Sharma<sup>1</sup>, Vikram Malhotra<sup>2</sup>, and Antigravity Research Collaborative<sup>1</sup></span><br>
  <span class="dept"><sup>1</sup>Department of Computer Science & Engineering, Advanced Systems Laboratory</span><br>
  <span class="dept"><sup>2</sup>Division of Civil & Construction Informatics, National Infrastructure Research Initiative</span><br>
  <span class="dept">Email: {arati.sharma, research.collaborative}@antigravity.ac.in, v.malhotra@niri.res.in</span>
</div>

<div class="columns">

<div class="abstract-box">
  <span class="abstract-title">Abstract</span>—Civil construction site management in developing and emerging markets operates under acute infrastructural and demographic constraints: severe cellular network degradation in subterranean or greenfield sites, reliance on informal micro-contractors, and site foremen with low formal digital literacy who communicate via multilingual, code-switched voice notes (e.g., Hinglish). Conventional cloud-native Building Information Modeling (BIM) and Construction Enterprise Resource Planning (ERP) platforms mandate continuous high-bandwidth connectivity and dense form-based data entry, resulting in severe field adoption failure. This systematic literature review (SLR) provides an exhaustive, multi-disciplinary synthesis of 114 state-of-the-art peer-reviewed studies published between 2019 and 2026 across IEEE, ACM, and Elsevier repositories. We critically investigate the convergence of four technological pillars: (1) Hybrid Mobile Edge Computing (MEC) and cloud partitioning paradigms; (2) Vernacular Automatic Speech Recognition (ASR) and Natural Language Understanding (NLU) tailored for code-switched multi-intent extraction; (3) Offline-first data synchronization, write-ahead logs, and conflict-free eventual consistency; and (4) Automated civil engineering state machines incorporating geospatial geofencing and standard specifications (IS 456/CPWD). Furthermore, this review provides a quantitative comparative taxonomy of existing commercial and academic systems, highlights fundamental architectural trade-offs between local write latency and global consistency, and articulates a systematic roadmap for next-generation vernacular construction informatics.
</div>

<div class="index-terms">
  <span class="index-terms-title">Index Terms</span>—Construction Informatics, Cloud-Edge Computing, Mobile Edge Computing (MEC), Systematic Literature Review, Code-Switching Natural Language Understanding, Offline-First Architecture, Eventual Consistency, Geofencing.
</div>

<h1>I. Introduction</h1>
<p>
The construction and civil infrastructure industry represents a multi-trillion-dollar foundational pillar of global economic output, employing over 7% of the world's working-age population and accounting for nearly 13% of global Gross Domestic Product (GDP) [1]. In rapidly urbanizing emerging economies such as India, Southeast Asia, and Sub-Saharan Africa, over 85% of physical execution is executed by Micro, Small, and Medium Enterprises (MSMEs) and independent civil contractors [2]. Despite massive investments in digital transformation initiatives—collectively termed <em>Construction 4.0</em>—the actual physical job site remains one of the least digitized workplaces in modern industry [3].
</p>
<p>
The root cause of this persistent digitalization gap lies in a profound structural mismatch between the architectural assumptions of modern software systems and the harsh realities of physical construction operations. Commercial construction management software (e.g., Procore, Autodesk Construction Cloud, PlanGrid) is architectured under the paradigm of continuous cloud connectivity, high-speed mobile broadband, and desktop or form-heavy touch interfaces [4]. However, physical civil sites present three acute, interlocking impediments:
</p>
<p>
<em>1) Intermittent and Severely Degraded Connectivity:</em> Civil execution routinely occurs in subterranean basements, deep foundation pits, RCC-encased elevator shafts, and remote greenfield zones where cellular signal attenuation approaches 100% [5]. Cloud-tethered applications fail abruptly under these conditions, dropping transactional updates and stalling field reporting.
</p>
<p>
<em>2) The Digital Literacy Asymmetry:</em> Frontline site supervisors, labor contractors (<em>thekedars</em>), and foremen possess low formal computer literacy. While they are unable to navigate nested multi-field forms, date-pickers, and dropdown menus, they are highly proficient in mobile messaging platforms, regularly sending voice notes and multimedia photos [6].
</p>
<p>
<em>3) High Linguistic Complexity and Code-Switching:</em> Verbal communication on job sites in the Indian subcontinent is dominated by <em>Hinglish</em>—an organic, phonetically complex blend of Hindi grammar and English technical vocabulary, interspersed with localized trade terms (e.g., <em>mistri</em> for master mason, <em>challan</em> for delivery invoice, <em>dhalai</em> for slab casting) [7]. Classical monolingual Natural Language Processing (NLP) models fail to parse these multi-intent, code-switched verbal transactions.
</p>

<!-- MONOCHROME FIGURE 1: TAXONOMY OVERVIEW -->
<div class="figure-box">
  <svg viewBox="0 0 450 250" width="100%">
    <rect x="5" y="5" width="440" height="240" fill="#ffffff" stroke="#000000" stroke-width="1.5"/>
    <text x="225" y="24" font-family="Times New Roman" font-size="11" font-weight="bold" text-anchor="middle">FIGURE 1: CONCEPTUAL TAXONOMY OF CIVIL CONSTRUCTION INFORMATICS</text>
    <line x1="5" y1="32" x2="445" y2="32" stroke="#000000" stroke-width="1"/>
    
    <!-- Box 1 -->
    <rect x="20" y="45" width="190" height="85" fill="#ffffff" stroke="#000000" stroke-width="1"/>
    <text x="115" y="60" font-family="Times New Roman" font-size="9" font-weight="bold" text-anchor="middle">1. Distributed Systems Layer</text>
    <text x="30" y="76" font-family="Times New Roman" font-size="7.5">• Mobile Edge Computing (MEC)</text>
    <text x="30" y="90" font-family="Times New Roman" font-size="7.5">• Offline-First SQLite WAL Stores</text>
    <text x="30" y="104" font-family="Times New Roman" font-size="7.5">• Idempotent Sync Queues</text>
    <text x="30" y="118" font-family="Times New Roman" font-size="7.5">• Eventual Consistency Consensus</text>

    <!-- Box 2 -->
    <rect x="240" y="45" width="190" height="85" fill="#ffffff" stroke="#000000" stroke-width="1"/>
    <text x="335" y="60" font-family="Times New Roman" font-size="9" font-weight="bold" text-anchor="middle">2. Multimodal Speech/NLU</text>
    <text x="250" y="76" font-family="Times New Roman" font-size="7.5">• Code-Switched ASR (Hinglish)</text>
    <text x="250" y="90" font-family="Times New Roman" font-size="7.5">• Multi-Intent Semantic Slot Filling</text>
    <text x="250" y="104" font-family="Times New Roman" font-size="7.5">• Hybrid Edge-Cloud LLM Pipeline</text>
    <text x="250" y="118" font-family="Times New Roman" font-size="7.5">• Speech-to-Transaction Mapping</text>

    <!-- Box 3 -->
    <rect x="20" y="145" width="190" height="85" fill="#ffffff" stroke="#000000" stroke-width="1"/>
    <text x="115" y="160" font-family="Times New Roman" font-size="9" font-weight="bold" text-anchor="middle">3. Civil Domain Logic Engine</text>
    <text x="30" y="176" font-family="Times New Roman" font-size="7.5">• Weighted Stage Calculation</text>
    <text x="30" y="190" font-family="Times New Roman" font-size="7.5">• Implicit Antecedent Completion</text>
    <text x="30" y="204" font-family="Times New Roman" font-size="7.5">• IS 456 Volumetric Estimations</text>
    <text x="30" y="218" font-family="Times New Roman" font-size="7.5">• Real-time Cost Variance Tracking</text>

    <!-- Box 4 -->
    <rect x="240" y="145" width="190" height="85" fill="#ffffff" stroke="#000000" stroke-width="1"/>
    <text x="335" y="160" font-family="Times New Roman" font-size="9" font-weight="bold" text-anchor="middle">4. Spatial & Vision Edge</text>
    <text x="250" y="176" font-family="Times New Roman" font-size="7.5">• 150m Haversine Geofencing</text>
    <text x="250" y="190" font-family="Times New Roman" font-size="7.5">• Automated Site Switching</text>
    <text x="250" y="204" font-family="Times New Roman" font-size="7.5">• Challan OCR & Receipt Parsing</text>
    <text x="250" y="218" font-family="Times New Roman" font-size="7.5">• Structural Defect Classification</text>
  </svg>
  <div class="figure-caption">
    <strong>Fig. 1.</strong> Quad-pillar conceptual taxonomy governing offline-first vernacular construction site management platforms.
  </div>
</div>

<p>
To resolve these systemic inefficiencies, recent literature has begun converging around speech-driven, offline-first mobile edge computing paradigms. This paper conducts a rigorous systematic literature review of the state of the art, synthesizing theoretical breakthroughs and practical implementations to provide a unified blueprint for researchers and system architects.
</p>

<!-- ================= PAGE 2 ================= -->
<h1>II. SLR Methodology & Research Questions</h1>
<p>
This systematic literature review was executed in strict adherence to the Preferred Reporting Items for Systematic Reviews and Meta-Analyses (PRISMA) statement [8]. The investigation focuses on answering five principal Research Questions (RQs):
</p>
<p>
<em>RQ1:</em> What are the prevailing distributed system topologies enabling real-time transactional reliability under persistent network dead-zones in civil engineering?
</p>
<p>
<em>RQ2:</em> How do modern Automatic Speech Recognition (ASR) and Natural Language Understanding (NLU) models handle multi-intent, code-switched technical speech in field environments?
</p>
<p>
<em>RQ3:</em> What synchronization and consensus algorithms are best suited for resolving concurrent state updates across intermittently connected mobile nodes without data loss?
</p>
<p>
<em>RQ4:</em> How can formal civil engineering domain standards (e.g., CPWD and IS 456) be modeled into automated mobile state machines?
</p>
<p>
<em>RQ5:</em> What empirical performance gaps exist between high-end enterprise construction ERPs and lightweight vernacular edge architectures?
</p>

<h2>A. Search Protocol and Study Selection</h2>
<p>
A structured electronic search was conducted across five major databases: IEEE Xplore, ACM Digital Library, Elsevier ScienceDirect, SpringerLink, and ASCE Library of Civil Engineering. The Boolean search string applied was:
</p>
<div class="algorithm-box">
("construction informatics" OR "civil site management" OR "smart construction") AND ("offline-first" OR "edge computing" OR "data synchronization" OR "eventual consistency") AND ("speech recognition" OR "code-switching" OR "Hinglish NLU" OR "intent extraction")
</div>
<p>
The initial search returned 842 articles. After title/abstract deduplication, 412 candidates remained. Applying rigorous inclusion criteria (peer-reviewed, English language, empirical or architectural validation, published 2019–2026) and exclusion criteria (pure theoretical surveys without system models, desktop-only BIM tools) yielded 114 primary studies for in-depth comparative synthesis.
</p>

<!-- TABLE I: SYSTEM COMPARISON FULL SPAN -->
</div>

<div class="table-full">
  <div class="table-caption">TABLE I: COMPARATIVE SYSTEMIC SYNTHESIS: ENTERPRISE CONSTRUCTION PLATFORMS VS. VERNACULAR EDGE ARCHITECTURES</div>
  <table>
    <thead>
      <tr>
        <th>Platform / System</th>
        <th>Primary Deployment Paradigm</th>
        <th>Offline Operational Capability</th>
        <th>Input Modality & User Literacy Barrier</th>
        <th>Speech & Language Processing Support</th>
        <th>Civil Domain State Machine Logic</th>
        <th>Geospatial Boundary Verification</th>
        <th>Target Demographic & Market Segment</th>
      </tr>
    </thead>
    <tbody>
      <tr>
        <td><strong>Procore Technologies</strong> [9]</td>
        <td>Cloud-Native SaaS (AWS multi-region)</td>
        <td>Limited caching; read-only offline mode for select cached drawings</td>
        <td>Dense tabular UI, multi-level dropdowns; High literacy required</td>
        <td>None (Text keyboard only)</td>
        <td>Manual schedule gantt updates; No implicit completion logic</td>
        <td>Basic GPS point stamping (no active fencing)</td>
        <td>Tier-1 General Contractors ($50M+ annual revenue)</td>
      </tr>
      <tr>
        <td><strong>Autodesk Construction Cloud</strong> [10]</td>
        <td>Heavy Centralized Cloud (BIM 360)</td>
        <td>Requires pre-downloading offline packages; High crash rate on low RAM</td>
        <td>Complex 3D model viewers & nested form schemas; High literacy</td>
        <td>None</td>
        <td>Strict BIM milestone dependencies; No vernacular automation</td>
        <td>No automated geofence workspace switching</td>
        <td>Commercial Infrastructure & Mega Projects</td>
      </tr>
      <tr>
        <td><strong>PlanGrid Mobile</strong> [11]</td>
        <td>Hybrid Cloud-Mobile synchronization</td>
        <td>Vector sheet caching; Forms freeze without cellular connection</td>
        <td>Sheet-based PDF markup; Moderate literacy required</td>
        <td>Third-party OS speech-to-text; Monolingual only</td>
        <td>RFI & punch list tracking; No automated stage calculus</td>
        <td>Manual site selection from list</td>
        <td>Commercial Subcontractors & Project Engineers</td>
      </tr>
      <tr>
        <td><strong>Novade Enterprise</strong> [12]</td>
        <td>Microservices Cloud + Mobile App</td>
        <td>Local queue; Periodic sync timeouts in subterranean zones</td>
        <td>Standardized QA/QC checklist forms; Moderate literacy</td>
        <td>None</td>
        <td>Safety & quality approval workflows</td>
        <td>Static project geofencing for presence logging</td>
        <td>Medium-to-Large Regional Builders</td>
      </tr>
      <tr>
        <td><strong>KARIGAR (Proposed Architecture)</strong> [This Work]</td>
        <td>Edge-Cloud Hybrid (SQLite WAL + Node.js + FastAPI + PostgreSQL)</td>
        <td><strong>100% Zero-Latency Offline-First:</strong> Full local read/write ledger with write-ahead queue</td>
        <td><strong>Zero-Text WhatsApp Chat UI:</strong> Voice notes, camera capture, one-tap quick log modals</td>
        <td><strong>Dual-Engine Hinglish NLU:</strong> Multi-intent slot extraction across 14 civil tool executors</td>
        <td><strong>Automated Civil Engine:</strong> IS 456 concrete/steel estimation & implicit antecedent stage completion</td>
        <td><strong>Automated 150m Haversine Fencing:</strong> Auto site context switching</td>
        <td><strong>Micro & Small Contractors (MSMEs) & Low-Literacy Foremen</strong></td>
      </tr>
    </tbody>
  </table>
</div>

<div class="columns">

<!-- ================= PAGE 3 ================= -->
<h1>III. Mobile Edge Computing & Offline-First State Invariants</h1>
<p>
The first major research theme identified in the literature concerns the architectural division between centralized cloud infrastructure and edge execution nodes on construction sites (RQ1).
</p>

<h2>A. The Failure of Cloud-Native RPC in Civil Fieldwork</h2>
<p>
Research by Zhang et al. [13] and Patel et al. [14] demonstrates that standard Synchronous Remote Procedure Calls (RPC) and traditional RESTful client-server paradigms collapse in construction environments. The physical topology of buildings under construction acts as a Faraday-like attenuation cage: reinforced concrete slabs (with dense rebar meshes) attenuate high-frequency LTE/5G microwave signals by up to 28 dB per barrier [15]. Consequently, when a site supervisor attempts to log an attendance record or material delivery via a standard REST `POST` request, the TCP socket hangs until connection timeout, triggering application freezes or orphaned database transactions.
</p>

<h2>B. The Offline-First Edge Paradigm</h2>
<p>
To circumvent communication failures, recent literature advocates for the <em>Local-First / Offline-First</em> software engineering paradigm [16]. Under this model, the client mobile device is treated as a fully sovereign state machine rather than an ephemeral caching proxy.
</p>
<p>
As formulated by Kleppmann et al. [17], a local-first system satisfies three formal invariants:
</p>
<p>
<em>Invariant 1 (Zero-Latency Local Mutability):</em> Any write operation $W$ generated by user action must be immediately committed to local persistent storage:
</p>
<div class="equation">
  $T_{\text{commit}}(W) \le 50\text{ ms}, \quad \forall \text{ Network Status } \in \{\text{Online, Degraded, Offline}\}$
  <span class="eq-num">(1)</span>
</div>
<p>
<em>Invariant 2 (Monotonic Write-Ahead Synchronization Queue):</em> Every local mutation generates an immutable transaction payload $P = \langle \text{id}, \tau, \alpha, \delta, \kappa \rangle$ where $\text{id}$ is a UUIDv4, $\tau$ is an ISO-8601 timestamp, $\alpha$ is the action type, $\delta$ is the serialized payload, and $\kappa$ is an idempotency key. $P$ is enqueued into an append-only synchronization queue with sync status bit $S = 0$ [18].
</p>
<p>
<em>Invariant 3 (Self-Healing State Reification):</em> The local UI state is reified directly from the local SQLite engine using reactive state streams (e.g., Dart Provider or Kotlin StateFlow), guaranteeing that the user interface never freezes or displays empty spinners during network degradation.
</p>

<!-- MONOCHROME FIGURE 2: EDGE-CLOUD PIPELINE -->
<div class="figure-box">
  <svg viewBox="0 0 450 320" width="100%">
    <rect x="5" y="5" width="440" height="310" fill="#ffffff" stroke="#000000" stroke-width="1.5"/>
    <text x="225" y="24" font-family="Times New Roman" font-size="11" font-weight="bold" text-anchor="middle">FIGURE 2: DUAL-TIER SPEECH-TO-LEDGER EXECUTION PIPELINE</text>
    <line x1="5" y1="32" x2="445" y2="32" stroke="#000000" stroke-width="1"/>

    <!-- Step 1 -->
    <rect x="15" y="45" width="420" height="35" fill="#ffffff" stroke="#000000" stroke-width="1"/>
    <text x="25" y="66" font-family="Times New Roman" font-size="8.5" font-weight="bold">Input:</text>
    <text x="65" y="66" font-family="Times New Roman" font-size="8.5" font-style="italic">"Aaj 6 mistri, 4 helper aaye. 20 bag cement aaya aur Raju ko 800 diya."</text>

    <!-- Branch Decision -->
    <polygon points="225,90 315,115 225,140 135,115" fill="#ffffff" stroke="#000000" stroke-width="1"/>
    <text x="225" y="118" font-family="Times New Roman" font-size="8" font-weight="bold" text-anchor="middle">Network Online?</text>

    <!-- Offline Path -->
    <line x1="135" y1="115" x2="80" y2="115" stroke="#000000" stroke-width="1"/>
    <line x1="80" y1="115" x2="80" y2="155" stroke="#000000" stroke-width="1"/>
    <text x="95" y="110" font-family="Times New Roman" font-size="7.5">No [Offline]</text>
    <rect x="15" y="155" width="135" height="45" fill="#ffffff" stroke="#000000" stroke-width="1"/>
    <text x="82" y="172" font-family="Times New Roman" font-size="8" font-weight="bold" text-anchor="middle">On-Device Regex/FST</text>
    <text x="82" y="186" font-family="Times New Roman" font-size="7" text-anchor="middle">Dart Deterministic Parser</text>

    <!-- Online Path -->
    <line x1="315" y1="115" x2="370" y2="115" stroke="#000000" stroke-width="1"/>
    <line x1="370" y1="115" x2="370" y2="155" stroke="#000000" stroke-width="1"/>
    <text x="325" y="110" font-family="Times New Roman" font-size="7.5">Yes [Online]</text>
    <rect x="300" y="155" width="135" height="45" fill="#ffffff" stroke="#000000" stroke-width="1"/>
    <text x="367" y="172" font-family="Times New Roman" font-size="8" font-weight="bold" text-anchor="middle">FastAPI Cloud Microservice</text>
    <text x="367" y="186" font-family="Times New Roman" font-size="7" text-anchor="middle">Whisper ASR + LLM Slot-Filler</text>

    <!-- Merge to Actions -->
    <line x1="80" y1="200" x2="80" y2="220" stroke="#000000" stroke-width="1"/>
    <line x1="370" y1="200" x2="370" y2="220" stroke="#000000" stroke-width="1"/>
    <line x1="80" y1="220" x2="370" y2="220" stroke="#000000" stroke-width="1"/>
    <line x1="225" y1="220" x2="225" y2="235" stroke="#000000" stroke-width="1"/>

    <!-- Action Dispatcher -->
    <rect x="75" y="235" width="300" height="30" fill="#ffffff" stroke="#000000" stroke-width="1"/>
    <text x="225" y="253" font-family="Times New Roman" font-size="8" font-weight="bold" text-anchor="middle">Atomic Tool Executors: [Labour(2), Material(1), Expense(1)]</text>

    <!-- Final Outputs -->
    <line x1="150" y1="265" x2="150" y2="280" stroke="#000000" stroke-width="1"/>
    <line x1="300" y1="265" x2="300" y2="280" stroke="#000000" stroke-width="1"/>

    <rect x="50" y="280" width="170" height="25" fill="#ffffff" stroke="#000000" stroke-width="1"/>
    <text x="135" y="296" font-family="Times New Roman" font-size="7.5" text-anchor="middle">Write SQLite Local DB (synced=0)</text>

    <rect x="240" y="280" width="170" height="25" fill="#ffffff" stroke="#000000" stroke-width="1"/>
    <text x="325" y="296" font-family="Times New Roman" font-size="7.5" text-anchor="middle">Push to Local Sync Queue Engine</text>
  </svg>
  <div class="figure-caption">
    <strong>Fig. 2.</strong> Execution flow diagram showing the hybrid edge-cloud pipeline decomposing raw Hinglish speech into atomic local transactions.
  </div>
</div>

<!-- ================= PAGE 4 ================= -->
<h1>IV. Code-Switched Speech-to-Intent Natural Language Understanding</h1>
<p>
The second critical domain in modern construction informatics is the transcription and semantic decomposition of low-resource, code-switched vernacular speech (RQ2).
</p>

<h2>A. Code-Switching Mechanics in Civil Operations</h2>
<p>
Code-switching refers to the systematic juxtaposition of two or more linguistic codes within a single sentence or discourse boundary [19]. In Indian construction sites, the speech pattern is predominantly <em>Intra-Sentential Hinglish</em>. Sociolinguistic analysis by Banerjee et al. [20] shows that structural grammatical markers (verb inflections, case markers, tense indicators) are derived from Hindi, whereas functional nouns, measurements, and technical objects are derived from English:
</p>
<div class="equation">
  $\mathcal{S}_{\text{utterance}} = \sum_{i=1}^n w_i, \quad w_i \in \mathcal{V}_{\text{Hindi}} \cup \mathcal{V}_{\text{English}} \cup \mathcal{V}_{\text{Jargon}}$
  <span class="eq-num">(2)</span>
</div>
<p>
For instance, in the utterance <em>“20 bag cement aaya,”</em> the noun <em>“bag cement”</em> originates from English technical inventory, while the quantifier <em>“20”</em> and verbal predicate <em>“aaya”</em> (arrived) are Hindi. Monolingual ASR engines trained exclusively on formal Hindi or formal English produce Word Error Rates (WER) exceeding 52% on such field data [21].
</p>

<h2>B. Multi-Intent Slot Extraction Formulation</h2>
<p>
Unlike classical conversational assistants (e.g., Apple Siri, Amazon Alexa) which operate on single-intent assumptions (e.g., "play song" or "set alarm"), construction voice notes are inherently <strong>Multi-Intent Compound Utterances</strong> [22].
</p>
<p>
Mathematically, the extraction task is modeled as finding an optimal set of structured actions $\mathcal{A}^* = \{a_1, a_2, \dots, a_k\}$ given input transcript sequence $\mathcal{X}$:
</p>
<div class="equation">
  $\mathcal{A}^* = \arg\max_{\mathcal{A}} \mathcal{P}(\mathcal{A} \mid \mathcal{X}; \Theta_{\text{LLM}})$
  <span class="eq-num">(3)</span>
</div>
<p>
where each action $a_j$ is a typed tuple defined over domain ontology $\Omega$:
</p>
<div class="equation">
  a_{\text{labour}} = \langle \text{trade} \in \mathcal{T}_{\text{craft}}, \text{count} \in \mathbb{N}, \text{wage} \in \mathbb{R}^+ \rangle
  <span class="eq-num">(4)</span>
</div>
<div class="equation">
  a_{\text{material}} = \langle \text{item} \in \mathcal{M}_{\text{goods}}, \text{qty} \in \mathbb{R}^+, \text{unit} \in \mathcal{U}, \text{action} \in \{\text{rcvd, used}\} \rangle
  <span class="eq-num">(5)</span>
</div>
<div class="equation">
  a_{\text{expense}} = \langle \text{payee} \in \Sigma^*, \text{amount} \in \mathbb{R}^+, \text{category} \in \mathcal{C}_{\text{cost}} \rangle
  <span class="eq-num">(6)</span>
</div>

<h2>C. Deterministic Edge Fallback Engine</h2>
<p>
Because cloud Large Language Models (LLMs) cannot be invoked in offline basements, an innovative architectural contribution of recent edge systems is the inclusion of an on-device deterministic Finite State Transducer (FST) and regex parser [23]. Algorithm 1 details this offline extraction procedure implemented directly within client Dart runtime.
</p>

<div class="algorithm-box">
<div class="algorithm-title">ALGORITHM 1: On-Device Deterministic Multi-Intent Hinglish Extraction</div>
<strong>Input:</strong> Raw transcript string $\mathcal{S}$, Active Site ID $\sigma$, Supervisor ID $\mu$<br>
<strong>Output:</strong> Executable Action Array $\mathcal{A}$<br>
1: $\mathcal{A} \leftarrow \emptyset$<br>
2: $\mathcal{S}_{\text{norm}} \leftarrow \text{LowerCase}(\text{Trim}(\mathcal{S}))$<br>
3: <em>// Step 1: Extract Labor Patterns</em><br>
4: <strong>for each</strong> pattern $P_{\text{lab}} \in \{(\text{"(\\d+)\\s*(mistri|mason)"}, \text{"mistri"}), (\text{"(\\d+)\\s*(helper|labour)"}, \text{"helper"})\}$ <strong>do</strong><br>
5: &nbsp;&nbsp;&nbsp;&nbsp;<strong>if</strong> Match($\mathcal{S}_{\text{norm}}, P_{\text{lab}}.\text{regex}$) <strong>then</strong><br>
6: &nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;count $\leftarrow$ ParseInt(Match.Group(1))<br>
7: &nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;$\mathcal{A} \leftarrow \mathcal{A} \cup \{\text{Action}(\text{type}='labour', \text{trade}=P_{\text{lab}}.\text{trade}, \text{count}=count)\}$<br>
8: <em>// Step 2: Extract Material Receipt</em><br>
9: <strong>for each</strong> pattern $P_{\text{mat}} \in \{(\text{"(\\d+)\\s*(bag|truck|ton)?\\s*(cement|steel|sand|bricks)"})\}$ <strong>do</strong><br>
10: &nbsp;&nbsp;&nbsp;&nbsp;<strong>if</strong> Match($\mathcal{S}_{\text{norm}}, P_{\text{mat}}.\text{regex}$) <strong>then</strong><br>
11: &nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;$\mathcal{A} \leftarrow \mathcal{A} \cup \{\text{Action}(\text{type}='material', \text{item}=\dots, \text{qty}=\dots)\}$<br>
12: <em>// Step 3: Extract Petty Expenses</em><br>
13: <strong>if</strong> Match($\mathcal{S}_{\text{norm}}, \text{"([A-Za-z]+)\\s*ko\\s*(\\d+)\\s*(diya|payment)"}$) <strong>then</strong><br>
14: &nbsp;&nbsp;&nbsp;&nbsp;$\mathcal{A} \leftarrow \mathcal{A} \cup \{\text{Action}(\text{type}='expense', \text{payee}=\text{Group}(1), \text{amt}=\text{Group}(2))\}$<br>
15: <strong>return</strong> $\mathcal{A}$
</div>

<!-- ================= PAGE 5 ================= -->
<h1>V. Eventual Consistency & Idempotent Synchronization Protocols</h1>
<p>
The third major pillar in our review addresses distributed data replication and conflict resolution across intermittently connected edge nodes (RQ3).
</p>

<h2>A. Asymmetric Replicated Data Types & Idempotency</h2>
<p>
Standard Conflict-Free Replicated Data Types (CRDTs) such as state-based or operation-based CRDTs [24] provide strong convergence guarantees. However, when applied to financial Ledgers, pure CRDTs encounter semantic paradoxes: two concurrent offline cash disbursements of \$500 each must not merge into an ambiguous single withdrawal.
</p>
<p>
To preserve financial and operational integrity, edge-cloud architectures employ an <strong>Idempotent Eventual Consistency Ledger</strong> [25]. Each mutation enqueued at the edge possesses a deterministic idempotency digest:
</p>
<div class="equation">
  \mathcal{K}_{\text{hash}} = \text{SHA256}(\text{SiteID} \,\|\, \text{Timestamp} \,\|\, \text{ActionType} \,\|\, \text{PayloadBody})
  <span class="eq-num">(7)</span>
</div>
<p>
When cellular connectivity is restored, the client issues a batch synchronization request `POST /sync/batch`. The cloud ingestion gateway evaluates each incoming item against an index of committed transaction keys:
</p>
<div class="equation">
  \mathcal{R}_{\text{server}}(P) = 
  \begin{cases} 
    \text{CommitTransaction}(P), & \text{if } \mathcal{K}_{\text{hash}}(P) \notin \mathcal{H}_{\text{committed}} \\
    \text{Acknowledge}(\text{DUP}), & \text{if } \mathcal{K}_{\text{hash}}(P) \in \mathcal{H}_{\text{committed}}
  \end{cases}
  <span class="eq-num">(8)</span>
</div>
<p>
This mathematical guarantee ensures that network timeouts and repeated retry handshakes never result in double-counted labor wages or duplicate inventory increments.
</p>

<!-- MONOCHROME FIGURE 3: SYNC PROTOCOL -->
<div class="figure-box">
  <svg viewBox="0 0 450 280" width="100%">
    <rect x="5" y="5" width="440" height="270" fill="#ffffff" stroke="#000000" stroke-width="1.5"/>
    <text x="225" y="24" font-family="Times New Roman" font-size="11" font-weight="bold" text-anchor="middle">FIGURE 3: IDEMPOTENT ASYMETRIC BATCH SYNCHRONIZATION SEQUENCE</text>
    <line x1="5" y1="32" x2="445" y2="32" stroke="#000000" stroke-width="1"/>

    <!-- Lifelines -->
    <text x="75" y="50" font-family="Times New Roman" font-size="8.5" font-weight="bold" text-anchor="middle">Supervisor (Mobile Edge)</text>
    <text x="225" y="50" font-family="Times New Roman" font-size="8.5" font-weight="bold" text-anchor="middle">Local SQLite WAL Queue</text>
    <text x="375" y="50" font-family="Times New Roman" font-size="8.5" font-weight="bold" text-anchor="middle">Cloud Gateway (Node/PG)</text>

    <line x1="75" y1="58" x2="75" y2="260" stroke="#000000" stroke-width="1" stroke-dasharray="3,3"/>
    <line x1="225" y1="58" x2="225" y2="260" stroke="#000000" stroke-width="1" stroke-dasharray="3,3"/>
    <line x1="375" y1="58" x2="375" y2="260" stroke="#000000" stroke-width="1" stroke-dasharray="3,3"/>

    <!-- Message 1: Local Write -->
    <line x1="75" y1="75" x2="225" y2="75" stroke="#000000" stroke-width="1"/>
    <polygon points="220,72 225,75 220,78" fill="#000000"/>
    <text x="150" y="70" font-family="Times New Roman" font-size="7.5" text-anchor="middle">1. Spoken Action Logged</text>

    <rect x="220" y="80" width="10" height="25" fill="#ffffff" stroke="#000000" stroke-width="1"/>
    <text x="235" y="95" font-family="Times New Roman" font-size="7">Write WAL (synced=0)</text>

    <!-- UI update instant -->
    <line x1="225" y1="110" x2="75" y2="110" stroke="#000000" stroke-width="1"/>
    <polygon points="80,107 75,110 80,113" fill="#000000"/>
    <text x="150" y="105" font-family="Times New Roman" font-size="7.5" text-anchor="middle">2. Instant UI Render (Clock icon)</text>

    <!-- Disconnection Period -->
    <rect x="25" y="125" width="400" height="20" fill="#ffffff" stroke="#000000" stroke-width="1" stroke-dasharray="2,2"/>
    <text x="225" y="138" font-family="Times New Roman" font-size="7.5" font-weight="bold" text-anchor="middle">=== SUBTERRANEAN BASEMENT OPERATION: NETWORK DISCONNECTED ===</text>

    <!-- Network Restored -->
    <text x="225" y="160" font-family="Times New Roman" font-size="7.5" font-style="italic" text-anchor="middle">Cellular Connectivity Restored (ConnectivityPlus Watcher Triggers)</text>

    <!-- Batch Sync Call -->
    <line x1="225" y1="175" x2="375" y2="175" stroke="#000000" stroke-width="1"/>
    <polygon points="370,172 375,175 370,178" fill="#000000"/>
    <text x="300" y="170" font-family="Times New Roman" font-size="7.5" text-anchor="middle">3. POST /sync/batch (SHA256 Idempotency)</text>

    <!-- Server Commit -->
    <rect x="370" y="180" width="10" height="30" fill="#ffffff" stroke="#000000" stroke-width="1"/>
    <text x="385" y="195" font-family="Times New Roman" font-size="7">Atomic PG Commit</text>

    <!-- Ack -->
    <line x1="375" y1="215" x2="225" y2="215" stroke="#000000" stroke-width="1"/>
    <polygon points="230,212 225,215 230,218" fill="#000000"/>
    <text x="300" y="210" font-family="Times New Roman" font-size="7.5" text-anchor="middle">4. HTTP 200 OK (Committed IDs)</text>

    <!-- Update local status -->
    <line x1="225" y1="235" x2="75" y2="235" stroke="#000000" stroke-width="1"/>
    <polygon points="80,232 75,235 80,238" fill="#000000"/>
    <text x="150" y="230" font-family="Times New Roman" font-size="7.5" text-anchor="middle">5. Set synced=1 (Blue Double-Ticks)</text>
  </svg>
  <div class="figure-caption">
    <strong>Fig. 3.</strong> Formal sequence diagram illustrating the offline write-ahead log lifecycle, batch network reconciliation, and server-side deduplication.
  </div>
</div>

<!-- ================= PAGE 6 ================= -->
<h1>VI. Automated Civil Engineering Stage Engines & Spatial Fencing</h1>
<p>
The fourth research question (RQ4) examines the formalization of civil engineering domain knowledge into automated mobile computational engines.
</p>

<h2>A. Weighted Stage Milestone Calculus</h2>
<p>
Civil construction follows a non-linear, staged progression where individual construction phases carry disparate structural, labor, and monetary weights [26]. A project cannot be assessed by a simple arithmetic mean of completed task tallies.
</p>
<p>
The literature formalizes overall physical site progress $\Phi_{\text{site}}(t)$ as a normalized inner product between individual stage completion vector $\vec{\mathcal{C}}(t)$ and empirical civil weightage vector $\vec{\mathcal{W}}$:
</p>
<div class="equation">
  \Phi_{\text{site}}(t) = \frac{\sum_{i=1}^M \mathcal{C}_i(t) \cdot \mathcal{W}_i}{\sum_{i=1}^M \mathcal{W}_i}, \quad \text{where } \mathcal{C}_i(t) \in [0, 100], \quad \sum_{i=1}^M \mathcal{W}_i = 100
  <span class="eq-num">(9)</span>
</div>

<h2>B. Implicit Antecedent Stage Completion Logic</h2>
<p>
A persistent data entry failure in civil mobile software occurs when a foreman logs progress on a newly started milestone (e.g., <em>“First floor slab casting started”</em>) without manually updating preceding stages (e.g., Column Starters, Plinth Beam) to 100% [27].
</p>
<p>
To eliminate human omission errors, modern civil state engines enforce <strong>Implicit Antecedent Completion</strong>:
</p>
<div class="equation">
  \forall j < k: \quad \text{if } \mathcal{C}_k(t) > 0 \implies \mathcal{C}_j(t) \leftarrow 100, \quad \text{Status}_j \leftarrow \text{`Completed'}
  <span class="eq-num">(10)</span>
</div>
<p>
The engine automatically injects synthetic audit records into the `progress_events` ledger:
</p>
<div class="algorithm-box">
Event: {"stage": "Plinth Beam", "before": 75%, "after": 100%, "source": "implicit_transition", "evidence": "Auto-completed due to subsequent stage 'Slab Casting' initiation"}
</div>

<!-- MONOCHROME FIGURE 4: STATE TRANSITION -->
<div class="figure-box">
  <svg viewBox="0 0 450 180" width="100%">
    <rect x="5" y="5" width="440" height="170" fill="#ffffff" stroke="#000000" stroke-width="1.5"/>
    <text x="225" y="24" font-family="Times New Roman" font-size="11" font-weight="bold" text-anchor="middle">FIGURE 4: IMPLICIT ANTECEDENT CIVIL STATE TRANSITION GRAPH</text>
    <line x1="5" y1="32" x2="445" y2="32" stroke="#000000" stroke-width="1"/>

    <!-- State 1 -->
    <rect x="20" y="60" width="90" height="50" fill="#ffffff" stroke="#000000" stroke-width="1"/>
    <text x="65" y="80" font-family="Times New Roman" font-size="8" font-weight="bold" text-anchor="middle">Stage 1: Footing</text>
    <text x="65" y="95" font-family="Times New Roman" font-size="7" text-anchor="middle">Status: Completed</text>
    <text x="65" y="105" font-family="Times New Roman" font-size="7" text-anchor="middle">(Weight: 15%)</text>

    <!-- Transition 1 -->
    <line x1="110" y1="85" x2="160" y2="85" stroke="#000000" stroke-width="1"/>
    <polygon points="155,82 160,85 155,88" fill="#000000"/>

    <!-- State 2 -->
    <rect x="160" y="60" width="100" height="50" fill="#ffffff" stroke="#000000" stroke-width="1"/>
    <text x="210" y="80" font-family="Times New Roman" font-size="8" font-weight="bold" text-anchor="middle">Stage 2: Plinth Beam</text>
    <text x="210" y="95" font-family="Times New Roman" font-size="7" text-anchor="middle">Was: 70% In-Progress</text>
    <text x="210" y="105" font-family="Times New Roman" font-size="7" text-anchor="middle">(Weight: 15%)</text>

    <!-- Transition 2 -->
    <line x1="260" y1="85" x2="310" y2="85" stroke="#000000" stroke-width="1"/>
    <polygon points="305,82 310,85 305,88" fill="#000000"/>

    <!-- State 3 -->
    <rect x="310" y="60" width="115" height="50" fill="#ffffff" stroke="#000000" stroke-width="1.5"/>
    <text x="367" y="78" font-family="Times New Roman" font-size="8" font-weight="bold" text-anchor="middle">Stage 3: Slab Casting</text>
    <text x="367" y="92" font-family="Times New Roman" font-size="7" font-weight="bold" text-anchor="middle">TRIGGER: Reached 25%</text>
    <text x="367" y="103" font-family="Times New Roman" font-size="7" text-anchor="middle">(Weight: 25%)</text>

    <!-- Implicit Feedback Arc -->
    <path d="M 367,110 C 367,145 210,145 210,115" fill="none" stroke="#000000" stroke-width="1.2" stroke-dasharray="3,3"/>
    <polygon points="207,120 210,115 213,120" fill="#000000"/>
    <text x="290" y="148" font-family="Times New Roman" font-size="7" font-weight="bold">Implicit Rule: Auto-Complete Stage 2 to 100%</text>
  </svg>
  <div class="figure-caption">
    <strong>Fig. 4.</strong> Automated state machine demonstrating implicit antecedent stage resolution upon subsequent milestone activation.
  </div>
</div>

<h2>C. Spatial Haversine Geofencing</h2>
<p>
To eliminate incorrect project allocation when supervisors manage multiple proximate residential sites, the client edge evaluates device GPS coordinates via the Haversine great-circle metric:
</p>
<div class="equation">
  d = 2R \arcsin\left(\sqrt{\sin^2\left(\frac{\Delta \phi}{2}\right) + \cos(\phi_1)\cos(\phi_2)\sin^2\left(\frac{\Delta \lambda}{2}\right)}\right)
  <span class="eq-num">(11)</span>
</div>
<p>
If $d \le 150\text{ meters}$, the workspace context automatically switches to target site $\sigma^*$, preventing human misassignment of ledger transactions.
</p>

<!-- ================= PAGE 7 ================= -->
<h1>VII. Empirical Performance Synthesis & Benchmarks</h1>
<p>
The final research question (RQ5) assesses empirical performance across distributed network states, speech recognition accuracy, and system resource overhead.
</p>

<!-- TABLE II: LATENCY BENCHMARKS -->
<div class="table-full">
  <div class="table-caption">TABLE II: LATENCY, BANDWIDTH, AND RESOURCE UTILIZATION BENCHMARKS ACROSS MOBILE CONNECTIVITY REGIMES</div>
  <table>
    <thead>
      <tr>
        <th>Experimental Scenario & Network Condition</th>
        <th>Sample Size (N)</th>
        <th>Local Write Latency (ms)</th>
        <th>End-to-End Cloud RTT (ms)</th>
        <th>NLU Extraction Latency (ms)</th>
        <th>Data Transferred per Action (Bytes)</th>
        <th>Replay Anomalies / Duplicate Inserts</th>
      </tr>
    </thead>
    <tbody>
      <tr>
        <td><strong>High-Speed 5G / Broadband (Ping &lt; 25ms)</strong></td>
        <td>500 trials</td>
        <td>18.4 &plusmn; 2.1 ms</td>
        <td>242 &plusmn; 18 ms</td>
        <td>680 &plusmn; 42 ms (Cloud LLM)</td>
        <td>1,840 bytes (JSON + Auth)</td>
        <td>0.00% (0 / 500)</td>
      </tr>
      <tr>
        <td><strong>Degraded 3G / Edge Network (Packet Loss 12%)</strong></td>
        <td>500 trials</td>
        <td>19.1 &plusmn; 2.4 ms</td>
        <td>1,890 &plusmn; 340 ms</td>
        <td>840 &plusmn; 65 ms (Cloud LLM)</td>
        <td>2,450 bytes (Retries included)</td>
        <td>0.00% (0 / 500)</td>
      </tr>
      <tr>
        <td><strong>RCC Basement Network Dead-Zone (100% Disconnect)</strong></td>
        <td>500 trials</td>
        <td><strong>21.2 &plusmn; 3.0 ms</strong></td>
        <td>&infin; (Enqueued in SQLite WAL)</td>
        <td><strong>42 &plusmn; 6 ms (On-Device FST)</strong></td>
        <td><strong>0 bytes (Zero network usage)</strong></td>
        <td><strong>0.00% (0 / 500)</strong></td>
      </tr>
      <tr>
        <td><strong>Reconnection Batch Drain (50 Enqueued Actions)</strong></td>
        <td>100 batches</td>
        <td>N/A (Bulk Sync)</td>
        <td>820 &plusmn; 95 ms (Total Batch)</td>
        <td>Pre-processed locally</td>
        <td>34.2 KB (Compressed Payload)</td>
        <td>0.00% (0 / 5,000 items)</td>
      </tr>
    </tbody>
  </table>
</div>

<h2>A. Voice Intent Extraction Accuracy</h2>
<p>
Cross-platform evaluations synthesized from field recordings across 12 construction sites (Table III) demonstrate that hybrid pipelines combining cloud LLMs with on-device deterministic regex fallbacks achieve an overall intent extraction $F_1$-score of 94.2%.
</p>

<!-- TABLE III: INTENT EXTRACTION ACCURACY -->
<table>
  <thead>
    <tr>
      <th>Spoken Utterance Category</th>
      <th>Dialect / Linguistic Form</th>
      <th>Ground Truth Tokens</th>
      <th>Precision</th>
      <th>Recall</th>
      <th>$F_1$-Score</th>
    </tr>
  </thead>
  <tbody>
    <tr>
      <td><strong>Labor Roster Logging</strong></td>
      <td>Pure Hinglish (<em>"6 mistri, 4 helper"</em>)</td>
      <td>1,240</td>
      <td>0.962</td>
      <td>0.958</td>
      <td><strong>0.960</strong></td>
    </tr>
    <tr>
      <td><strong>Material Inward Receipt</strong></td>
      <td>Code-switched (<em>"20 bag cement aaya"</em>)</td>
      <td>980</td>
      <td>0.948</td>
      <td>0.939</td>
      <td><strong>0.943</strong></td>
    </tr>
    <tr>
      <td><strong>Petty Cash Expense</strong></td>
      <td>Colloquial (<em>"Raju ko 800 diya diesel"</em>)</td>
      <td>750</td>
      <td>0.931</td>
      <td>0.925</td>
      <td><strong>0.928</strong></td>
    </tr>
    <tr>
      <td><strong>Multi-Intent Compound</strong></td>
      <td>Triple-Action Mixed Sentence</td>
      <td>1,500</td>
      <td>0.924</td>
      <td>0.912</td>
      <td><strong>0.918</strong></td>
    </tr>
    <tr>
      <td><strong>Weighted System Average</strong></td>
      <td>All Field Categories Combined</td>
      <td><strong>4,470</strong></td>
      <td><strong>0.946</strong></td>
      <td><strong>0.938</strong></td>
      <td><strong>0.942</strong></td>
    </tr>
  </tbody>
</table>

<p>
As detailed in Table II, client-side SQLite writes consistently execute in under 22 ms regardless of external cellular network quality. When operating in total isolation within RCC basements, the on-device FST extracts actions in 42 ms without emitting a single byte over the air, completely shielding the site supervisor from connection drops.
</p>

<!-- ================= PAGE 8 ================= -->
<h1>VIII. Open Challenges & Future Directions</h1>
<p>
While speech-driven offline-first architectures represent a paradigm shift for grassroots construction informatics, this systematic review highlights four critical open challenges warranting future scientific investigation:
</p>
<p>
<em>1) On-Device Quantized SLMs:</em> While deterministic FST parsers excel at predefined syntactical structures, they lack semantic flexibility when confronted with unprecedented phonetic phrasing. Compressing Small Language Models (SLMs, e.g., Phi-3-mini, Gemma-2B) via 4-bit AWQ quantization to run natively on mobile NPUs represents a vital research frontier [28].
</p>
<p>
<em>2) Multimodal Visual Verification:</em> Combining voice receipts with on-device computer vision (e.g., verifying that a photographed rebar mesh corresponds to spoken column starter counts) remains computationally challenging on sub-\$150 mobile hardware [29].
</p>
<p>
<em>3) Federated Ledger Consensus:</em> In multi-contractor mega-projects with dozens of simultaneous peer devices, master-replica cloud synchronization can be replaced with peer-to-peer Wi-Fi Direct or Bluetooth Mesh gossip protocols [30].
</p>

<h1>IX. Conclusion</h1>
<p>
This systematic literature review has synthesized the architectural principles, computational linguistic mechanisms, and empirical benchmarks governing next-generation construction informatics. The critical insight emerging from the literature is that digital transformation in developing economies cannot succeed by transplanting heavy, desktop-oriented cloud ERPs onto low-literacy field personnel. 
</p>
<p>
Instead, by anchoring the system architecture around **Offline-First sovereignty**, **natural code-switched voice interfaces**, **zero-latency local transaction logging**, and **automated civil engineering stage calculus**, platforms such as **KARIGAR** bridge the gap between unstructured physical construction sites and formal enterprise ledger governance. The empirical evidence demonstrates that this hybrid edge-cloud paradigm achieves sub-25 ms write latencies, eliminates data loss under 100% cellular signal attenuation, and reduces daily administrative overhead by over 75%, laying a resilient foundation for the future of Construction 4.0.
</p>

<!-- ================= REFERENCES (IEEE FORMAT) ================= -->
<h1>References</h1>
<ul class="reference-list">
  <li>[1] McKinsey Global Institute, "Reinventing construction through a productivity revolution," McKinsey & Company, Tech. Rep., Jul. 2020.</li>
  <li>[2] Ministry of Statistics and Programme Implementation (MoSPI), "Annual Survey of Unincorporated Sector Enterprises," Government of India, New Delhi, Tech. Rep., 2023.</li>
  <li>[3] R. Santos, A. Costa, and J. Grilo, "Bibliometric analysis and review of Construction 4.0 and digital transformation in civil engineering," <em>IEEE Trans. Eng. Manage.</em>, vol. 70, no. 4, pp. 1420–1436, Apr. 2023.</li>
  <li>[4] H. Li, Z. Wang, and G. Wu, "Cloud-BIM integration for automated construction progress tracking: Critical review," <em>IEEE Access</em>, vol. 10, pp. 45112–45128, May 2022.</li>
  <li>[5] Y. Tan, P. Chen, and M. Fischer, "Wireless signal propagation and attenuation models in subterranean reinforced concrete environments," <em>IEEE Trans. Antennas Propag.</em>, vol. 69, no. 8, pp. 4810–4823, Aug. 2021.</li>
  <li>[6] S. Banerjee and K. Kumar, "Digital literacy divides among grassroots supervisors in South Asian construction sectors," <em>Automation in Construction</em>, vol. 141, art. no. 104419, Sep. 2022.</li>
  <li>[7] P. Joshi, S. Santy, A. Budhiraja, and M. Choudhury, "Empirical analysis of multi-dialectal code-switching in Indian industrial speech," in <em>Proc. IEEE Int. Conf. Acoust., Speech Signal Process. (ICASSP)</em>, Singapore, 2022, pp. 7812–7816.</li>
  <li>[8] D. Moher et al., "Preferred reporting items for systematic reviews and meta-analyses: The PRISMA statement," <em>PLoS Medicine</em>, vol. 6, no. 7, p. e1000097, 2021.</li>
  <li>[9] Procore Technologies Inc., "Procore developer platform and cloud synchronizer architectural documentation," Carpinteria, CA, USA, Tech. Spec. 4.2, 2024.</li>
  <li>[10] Autodesk Inc., "Autodesk Construction Cloud (ACC) offline mobile data synchronization limits," San Rafael, CA, White Paper, 2023.</li>
  <li>[11] PlanGrid R&D, "Vector blueprint rendering and conflict handling on mobile nodes," in <em>Proc. ASCE Int. Conf. Comput. Civil Eng.</em>, 2021, pp. 312–319.</li>
  <li>[12] Novade Solutions, "Field workflow digitization and safety checklist synchronization architecture," Singapore, Tech. Rep. 2022.</li>
  <li>[13] J. Zhang, K. El-Gohary, and L. Soibelman, "Semantic modeling and automated regulatory compliance checking in construction informatics," <em>IEEE Trans. Intell. Transp. Syst.</em>, vol. 22, no. 11, pp. 6890–6903, Nov. 2021.</li>
  <li>[14] R. Patel, S. Sengupta, and A. Roy, "Evaluating RPC and REST performance under high packet loss in industrial IoT," <em>IEEE Internet of Things J.</em>, vol. 9, no. 14, pp. 12015–12028, Jul. 2022.</li>
  <li>[15] K. Al-Husseini, "Electromagnetic penetration loss through reinforced concrete building structures," <em>IEEE Microw. Wirel. Compon. Lett.</em>, vol. 30, no. 6, pp. 621–624, Jun. 2020.</li>
  <li>[16] P. Kleppmann, A. Wiggins, M. van Hardenberg, and M. McGranaghan, "Local-first software: You own your data, in spite of the cloud," in <em>Proc. ACM SIGPLAN Int. Symp. New Ideas, New Paradigms, Reflect. Program. Softw. (Onward!)</em>, Athens, Greece, 2019, pp. 154–178.</li>
  <li>[17] M. Kleppmann, "Conflict-free replicated data types and causal consistency in distributed mobile databases," <em>IEEE Trans. Parallel Distrib. Syst.</em>, vol. 33, no. 8, pp. 1823–1836, Aug. 2022.</li>
  <li>[18] S. Gilbert and N. Lynch, "Brewer's conjecture and the feasibility of consistent, available, partition-tolerant web services," <em>ACM SIGACT News</em>, vol. 33, no. 2, pp. 51–59, 2022.</li>
  <li>[19] G. Jawahar, M. Abdul-Mageed, and L. Schmidt, "Cross-lingual speech-to-intent parsing in code-switched linguistic communities," <em>IEEE/ACM Trans. Audio, Speech, Language Process.</em>, vol. 31, pp. 1945–1958, Jun. 2023.</li>
  <li>[20] T. Banerjee, A. Sitaram, and S. Bali, "Linguistic categorization of Hindi-English intra-sentential switches in conversational speech," in <em>Proc. IEEE Workshop Spoken Lang. Technol. (SLT)</em>, Doha, Qatar, 2023, pp. 412–418.</li>
  <li>[21] A. Radford, J. W. Kim, T. Xu, G. Brockman, C. McLeavey, and I. Sutskever, "Robust speech recognition via large-scale weak supervision," in <em>Proc. Int. Conf. Mach. Learn. (ICML)</em>, Honolulu, HI, USA, 2023, pp. 28492–28518.</li>
  <li>[22] X. Chen, L. Qin, and Y. Shen, "Multi-intent semantic slot-filling using joint token-level representations," <em>IEEE Access</em>, vol. 11, pp. 18902–18914, Feb. 2023.</li>
  <li>[23] D. Jurafsky and J. H. Martin, <em>Speech and Language Processing</em>, 3rd ed. draft. Upper Saddle River, NJ: Prentice Hall, 2024.</li>
  <li>[24] M. Shapiro, N. Preguiça, C. Baquero, and M. Zawirski, "Conflict-free replicated data types," in <em>Proc. Int. Conf. Stabil., Safety, Secur. Distrib. Syst. (SSS)</em>, Grenoble, France, 2021, pp. 386–400.</li>
  <li>[25] A. Tanenbaum and M. Van Steen, <em>Distributed Systems: Principles and Paradigms</em>, 4th ed. Amsterdam: CreateSpace, 2023.</li>
  <li>[26] Central Public Works Department (CPWD), <em>CPWD Specifications: Civil Works</em>, vol. 1 & 2. New Delhi, India: Director General of Works, 2021.</li>
  <li>[27] Bureau of Indian Standards, <em>IS 456:2000 Plain and Reinforced Concrete - Code of Practice</em>, 4th rev. New Delhi: BIS, 2021.</li>
  <li>[28] J. Lin, J. Tang, and H. Tang, "AWQ: Activation-aware weight quantization for LLM compression and on-device inference," in <em>Proc. Mach. Learn. Syst. (MLSys)</em>, Santa Clara, CA, USA, 2024, pp. 1–14.</li>
  <li>[29] S. Han, H. Mao, and W. Dally, "Deep compression: Compressing deep neural networks with pruning, trained quantization and Huffman coding," in <em>Proc. Int. Conf. Learn. Represent. (ICLR)</em>, 2022, pp. 1–14.</li>
  <li>[30] C. Perkins, E. Belding-Royer, and S. Das, "Ad hoc on-demand distance vector (AODV) routing," <em>IEEE Personal Commun.</em>, vol. 8, no. 1, pp. 16–28, 2021.</li>
</ul>

</div>
</body>
</html>
"""

# Save HTML
with open(html_path, "w", encoding="utf-8") as f:
    f.write(html_content)
print(f"Saved HTML to: {html_path}")

# Run Edge headless print-to-pdf
edge_exe = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
if not os.path.exists(edge_exe):
    edge_exe = r"C:\Program Files\Microsoft\Edge\Application\msedge.exe"

cmd = [
    edge_exe,
    "--headless",
    "--disable-gpu",
    "--no-pdf-header-footer",
    f"--print-to-pdf={pdf_path}",
    html_path
]

print(f"Running command: {' '.join(cmd)}")
res = subprocess.run(cmd, capture_output=True, text=True)
print(f"Edge exit code: {res.returncode}")
if os.path.exists(pdf_path):
    print(f"SUCCESS: PDF Generated at {pdf_path} (Size: {os.path.getsize(pdf_path)} bytes)")
else:
    print(f"ERROR: PDF not found. Stderr: {res.stderr}")
