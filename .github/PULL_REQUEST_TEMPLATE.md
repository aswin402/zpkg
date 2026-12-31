## Summary

- What changed and why?

## Checklist

- [ ] No hardcoded stacks, taps, language toolchains, or package managers introduced
- [ ] Added offline unit/integration tests covering the change
- [ ] `blood test --timeout 30` passes
- [ ] `blood check` passes
- [ ] `blood lint` reports 0 warnings and 0 errors
- [ ] `blood build zpkg.main --release -o ./zpkg` succeeds
