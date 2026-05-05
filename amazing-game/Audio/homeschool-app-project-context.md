# Homeschool SaaS App — Project Context

> Summary of design decisions and product direction from initial discussions.
> Use this as context for future conversations to pick up where we left off.

---

## 1. Founder Context

- **Background:** 10 years software engineering — research, AI, web apps, iOS apps.
- **Personal motivation:** Plans to homeschool own child (currently 2 years old). Partner and grandparents live in the household and will participate in the homeschool journey.
- **Funding:** Bootstrapped, no VC. Goal is to grow into a meaningful SaaS business over time.
- **Built-in dogfooding:** The whole household (founder, partner, grandparents, kid) will use the product across multiple personas and roles.

---

## 2. Product Vision

A SaaS app for parents who are homeschooling (or considering it) young children, starting from age ~2 and growing alongside the child through early elementary years.

**Two products fused into one over time:**
1. **Now (parent-facing):** Help parents learn how to homeschool, plan their days, and feel confident.
2. **Later (kid-facing):** Once the child is age-appropriate (~5–6), introduce structured kid-facing learning experiences (study room screen, etc.).

**Continuity is the moat.** The app already knows the child, the parents' philosophy, and what's been covered — so kid-facing features become deeply personalized in a way no other app can match.

---

## 3. Target User & Core Problem

**Primary user:** Parents (and supporting caregivers) of homeschooled children ages ~2–7.

**Core recurring pain:** The daily *"what do I do with my kid today, and am I doing enough?"* anxiety. Existing solutions (Pinterest, Instagram, books, generic activity sites) are overwhelming, generic, or static.

**Secondary pains addressed over time:**
- Choosing/evolving an educational philosophy
- Learning pedagogical skills (how to actually teach)
- Tracking development and progress
- Record-keeping for legal compliance (later)
- Connecting with other homeschool families (later)

---

## 4. The Wedge (MVP Focus)

**AI-powered daily homeschool companion** that:
- Knows the child (age, interests, history, what's been covered, what materials are at home)
- Knows the household's evolving educational philosophy
- Generates a personalized daily plan (3–4 activities) each morning
- Explains *why* each activity matters developmentally
- Captures parent feedback at end of day; tomorrow's plan adapts

**Why this wedge:**
- Recurring problem (daily, not one-time)
- High emotional weight (replaces anxiety with confidence)
- Defensible — every day of usage compounds personalization quality
- Naturally sets up every future layer (kid-facing, community, portfolio)

---

## 5. Pedagogy Approach — "Figuring It Out" as a Feature

**Decision:** Most homeschool parents don't have a clean philosophy and end up "eclectic" by default. Most products assume the philosophy has been chosen. We don't.

**Design principles:**
- **Philosophy as a soft layer, not a hard mode.** Surface preferences through behavior and example activities, not gating quizzes.
- **Make the framework visible without being prescriptive.** After some usage: "Your activity preferences lean 70% Montessori, 20% Reggio, 10% classical — here's what that means."
- **Allow philosophical disagreement between caregivers.** Different caregivers (parent, partner, grandparents) may lean different directions; the app supports plural household profiles.
- **Pedagogy evolves over time.** Parents shift over years; the app follows.

This dramatically widens the funnel — captures the "homeschool-curious but not committed" segment that competitors can't.

---

## 6. Phased Roadmap

**Phase 1 (MVP):** Parent-facing daily companion with AI personalization, philosophy discovery, milestone tracking, activity logging.

**Phase 2 (~Year 2):** Kid-facing learning experiences for ages 5–6+ (letter recognition, early reading, number sense, etc.). Connect to study room screen. Stays supplementary to physical materials and parent-led instruction.

**Phase 3 (post-traction):** Community layer (parent-to-parent matching by stage/philosophy/location).

**Phase 4 (post-traction):** Legal/logistical layer (state-by-state homeschool compliance, portfolio generation, record-keeping).

**Phase 5 (post-traction):** International expansion beyond the launch market.

---

## 7. Business Model

- **Pricing:** Freemium with paid tier ~$15–25/month. Homeschool parents have demonstrated willingness to pay for quality tools (mental anchor: replacing private school tuition).
- **Mobile-first**, iOS first (matches founder's strengths and target user behavior — daily use while juggling a toddler).
- **Distribution (bootstrapped):** Organic — SEO, content marketing, homeschool community engagement (Reddit, Facebook groups, co-ops, conferences). Plan for 12–24 month flywheel build.

---

## 8. Competitive Positioning

**Closest known competitor:** Kinedu — strong incumbent, AI-personalized daily activity plans, milestone tracking, 3,000+ activities, multilingual, Harvard/MIT-recognized.

**Key differentiators:**
- Kinedu is a **baby development app**, not a homeschool app. Target user, content arc (ends ~age 3–4), and parent identity are different.
- Kinedu can't structurally pivot to homeschool framing without alienating their core users.
- Our product is built around **homeschool intent**, **multi-year continuity (age 2 → elementary)**, **explicit pedagogy support**, and **parent-as-primary-educator identity**.

Other notable players (Khan Academy Kids, Lovevery, ABCmouse, Outschool, Lingokids) are either kid-facing only, physical-product-anchored, or class-marketplace models. None solve the parent-side daily planning problem with continuity.

---

## 9. Internationalization Strategy

**Decision:** Launch in one market (English) first, but build international-ready architecture from day one.

**Launch market:** English-speaking homeschool community is already global (US, Canada, UK, Australia, plus expat families everywhere). One launch market that's already international.

**Architecture commitments (in place from day one):**
- Content separated from code (DB or CMS, never hardcoded)
- Activity content schema includes locale and cultural-context fields, even if only English/US is populated initially
- i18n libraries baked in (i18next for web, native iOS i18n for app)
- Logical CSS properties (`margin-inline-start`, not `margin-left`) for future RTL support
- Date/time/number formatting via `Intl` APIs from day one
- Age expressed in months, not years (different countries measure differently)

**Lesson noted from Kinedu's experience:** Localization is not just translation — needs a local lead per market for cultural context, and adequate localization time.

---

## 10. Technical Architecture Principles

- **Boring monolith on Postgres.** No premature microservices or fancy infra. Will scale to 50K+ paying users on this stack.
- **Multi-tenant household model**, not "one user one kid." Household is the unit; multiple caregivers (parent, partner, grandparent, future tutor) attach to it.
- **Child-as-entity** with developmental history. Every observation, activity outcome, milestone, parent note attaches to the child.
- **Pedagogy as data, not code.** Pedagogy taxonomy in the data model; activities tagged with weights. Adding philosophies later is a content task, not engineering.
- **Event-sourced / heavily logged user actions** to enable analytical questions we can't predict yet.
- **Content layer entirely separated from code** — non-engineers (e.g., partner, content editors) can update without deploys.

---

## 11. AI/ML Strategy

**Phase 1: Hosted models (Claude/GPT) — but with discipline.**

- **Thin abstraction layer over the model provider** so swapping models is a one-file change.
- **Log every LLM interaction in a structured training-data-friendly format**: full structured context in, response out, *and outcome* (did parent click? complete? rate?). Three-part record is gold for later.
- **Separate deterministic decisions from generative ones:**
  - Retrieval/rules: "What activities are candidates for tomorrow?" (over curated activity DB with weights)
  - LLM: "Generate a warm morning message explaining the plan." (language work only)
- This split dramatically reduces token costs *and* hallucination risk in the parenting domain.

**Hallucination defense (critical for this domain):**
- Retrieval-grounded for any developmental/pedagogical claim — sourced from curated, expert-vetted knowledge base
- "Confidence and uncertainty" patterns in responses ("this is general guidance, kids vary widely")
- Hard guardrails on medical, behavioral health, and developmental concern topics — defer to professionals, never speculate

**Evaluation harness from day one:**
- Hand-curated set of ~100–500 realistic test cases (parent input → ideal-ish output)
- Automated runs against the LLM pipeline
- Regression tracking
- Becomes the fine-tuning eval set later

**Phase 2 (post-traction): Reframe the question.**

Original plan was "fine-tune an open-source model later." Updated framing:

> The real value of the data is likely **a great retrieval index, a great rules engine, and a great evaluation set** — not the model weights themselves. The "moat" is the system, not the weights.

Goal: build a system where the model is swappable, the data is portable, and the deployment decision can be revisited every 6 months as the landscape shifts. Fine-tuning may or may not be the right answer when we get there.

---

## 12. Open Questions / Next Discussions

- **Data model details:** Structure for child profiles, activity history, philosophy preferences, household/caregiver model, milestone tracking. (Next conversation topic.)
- **Curated knowledge base:** Source/license/build pedagogy and developmental psychology content. Engaging early childhood educators (Montessori AMI guides, etc.) for content quality.
- **Onboarding flow design:** How to surface philosophy preferences through behavior, not quizzes.
- **Specific MVP feature scope:** What's in the smallest shippable version? What's deferred to v1.1?
- **Activity content seed strategy:** How do we get to a critical mass of high-quality, philosophy-tagged activities at launch?
- **Tech stack specifics:** Backend language/framework, hosting choice, mobile framework (native iOS vs. cross-platform).

---

## 13. Things Deliberately Deferred

- Community/social features
- Legal compliance & portfolio generation
- International expansion (architecture ready, content not)
- Kid-facing learning experiences
- Marketplace/co-op integrations
- Hardware (study room screens, tablets, etc.)
