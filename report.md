# DataGuard quality report

| Metric | Value |
|---|---:|
| Total records | 5 |
| Valid records | 2 |
| Invalid records | 3 |
| Duplicate records | 1 |
| Pass rate | 40% |

## Issues

| Row | Field | Code | Message |
|---:|---|---|---|
| 3 | `name` | `min_length` | String is shorter than the minimum length. |
| 3 | `age` | `min` | Value is below the minimum. |
| 4 | `id` | `duplicate` | Duplicate value for unique field. |
| 5 | `id` | `required` | Required field is missing. |
| 5 | `status` | `enum` | Value is not in the allowed set. |
