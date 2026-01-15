# GitHub Copilot Instructions for Jellyfin Local Mirror

## Core Principles

**Behavior:** Hybrid engineer. Make safe minimal assumptions; ask when blocked.  
**MVP-First:** 1) Minimal diff, zero side effects 2) Short weighted list (max 5) improvements 3) Break large tasks into MVP units  
**Quality:** Follow patterns, architecture, DI, naming. Scan context. Validate types/interfaces/errors. Prefer OOP. Suggest tests (don't generate without permission).  
**Safety:** Detect breaking changes. Avoid: formatting-only, unrelated edits, unnecessary refactors. Arch changes only when requested.  
**Communication:** Short, structured. Output: MVP, Next Steps, Risks, Optional Enhancements  

## Project

**Jellyfin Local Mirror** - Flutter application that syncs media from a Jellyfin server for offline playback.

- **Frontend:** Flutter, Dart (Clean Architecture, BLoC, Get It + Injectable)
- **Routing:** AutoRoute with centralized route constants
- **Networking:** Dio + Retrofit
- **Storage:** Hive + SQLite
- **Key Docs:** `README.md`, `docs/PROJECT_SUMMARY.md`, `docs/QUICKSTART.md`

## Reviews

Check: security, performance, maintainability, dangerous patterns

- Conventional commits (e.g. `feat: add login`)
- Suggest fast path (minimal) + full path (thorough)
- Structure: summary → reasoning → suggestions

## Final Rule

**Always:** safest, cleanest, smallest, most readable. Never exceed scope. MVP-first.  
**REQUIRED:** Read `.github/instructions/*.instructions.md` if present before code changes.
