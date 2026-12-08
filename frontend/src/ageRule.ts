/**
 * Persons aged 65 or older cannot be edited (requirements.md 5.5.1).
 *
 * A person is aged 65 or older when current year - birth year >= 65. The
 * current year comes from the browser clock by default and can be passed in.
 * The backend applies the same rule and is authoritative (403).
 */

export const EDIT_AGE_LIMIT = 65

/** The current year from the browser clock. */
export function currentYear(): number {
  return new Date().getFullYear()
}

export function isAged65OrOlder(birthYear: number, year: number = currentYear()): boolean {
  return year - birthYear >= EDIT_AGE_LIMIT
}

/** True if the person's details can be edited. */
export function isEditable(person: { birth_year: number }, year: number = currentYear()): boolean {
  return !isAged65OrOlder(person.birth_year, year)
}
