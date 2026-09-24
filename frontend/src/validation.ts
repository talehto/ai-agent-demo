/**
 * Field validation of the add and edit form (requirements.md 3 and 3.1).
 *
 * The rules and the English messages are the same as in the backend
 * (app/schemas.py). The backend validation is authoritative.
 */
import type { PersonField, PersonFormErrors, PersonFormValues, PersonInput } from './types'

export const NAME_MAX_LENGTH = 30
export const CITY_MAX_LENGTH = 50
export const BIRTH_YEAR_MIN = 1900
export const BIRTH_YEAR_MAX = 2100

export const FIELD_LABELS: Record<PersonField, string> = {
  first_name: 'First name',
  last_name: 'Last name',
  birth_year: 'Birth year',
  city: 'City',
}

export const BIRTH_YEAR_MESSAGE = `Birth year must be an integer between ${BIRTH_YEAR_MIN} and ${BIRTH_YEAR_MAX}.`

// Unicode letters (any script) and hyphens only; at least one letter.
const NAME_CHARS_RE = /^[\p{L}-]+$/u
const HAS_LETTER_RE = /\p{L}/u
const INTEGER_RE = /^-?[0-9]+$/

/** Length in characters (code points), the same way the backend counts it. */
function charCount(value: string): number {
  return Array.from(value).length
}

function validateName(field: 'first_name' | 'last_name', value: string): string | undefined {
  const label = FIELD_LABELS[field]
  if (value === '') return `${label} is required.`
  if (charCount(value) > NAME_MAX_LENGTH) return `${label} must be at most ${NAME_MAX_LENGTH} characters.`
  if (!NAME_CHARS_RE.test(value) || !HAS_LETTER_RE.test(value)) {
    return `${label} may only contain letters and hyphens.`
  }
  return undefined
}

function validateBirthYear(value: string): string | undefined {
  if (value === '') return 'Birth year is required.'
  if (!INTEGER_RE.test(value)) return BIRTH_YEAR_MESSAGE
  const year = Number(value)
  if (year < BIRTH_YEAR_MIN || year > BIRTH_YEAR_MAX) return BIRTH_YEAR_MESSAGE
  return undefined
}

function validateCity(value: string): string | undefined {
  if (value === '') return 'City is required.'
  if (charCount(value) > CITY_MAX_LENGTH) return `City must be at most ${CITY_MAX_LENGTH} characters.`
  return undefined
}

export type ValidationResult =
  | { valid: true; input: PersonInput }
  | { valid: false; errors: PersonFormErrors }

/** Trim the form values and validate them. Returns the request body when valid. */
export function validatePerson(values: PersonFormValues): ValidationResult {
  const trimmed: PersonFormValues = {
    first_name: values.first_name.trim(),
    last_name: values.last_name.trim(),
    birth_year: values.birth_year.trim(),
    city: values.city.trim(),
  }

  const errors: PersonFormErrors = {}
  const firstName = validateName('first_name', trimmed.first_name)
  if (firstName) errors.first_name = firstName
  const lastName = validateName('last_name', trimmed.last_name)
  if (lastName) errors.last_name = lastName
  const birthYear = validateBirthYear(trimmed.birth_year)
  if (birthYear) errors.birth_year = birthYear
  const city = validateCity(trimmed.city)
  if (city) errors.city = city

  if (Object.keys(errors).length > 0) return { valid: false, errors }
  return {
    valid: true,
    input: {
      first_name: trimmed.first_name,
      last_name: trimmed.last_name,
      birth_year: Number(trimmed.birth_year),
      city: trimmed.city,
    },
  }
}
