/** A person as returned by the API (api-conventions.md 2). */
export interface Person {
  customer_number: string
  first_name: string
  last_name: string
  birth_year: number
  city: string
}

/** The editable fields of a person, i.e. the POST and PUT request body. */
export type PersonField = 'first_name' | 'last_name' | 'birth_year' | 'city'

export interface PersonInput {
  first_name: string
  last_name: string
  birth_year: number
  city: string
}

/** Raw text values of the add and edit form. */
export type PersonFormValues = Record<PersonField, string>

/** Per-field error messages of the add and edit form. */
export type PersonFormErrors = Partial<Record<PersonField, string>>

/** A column of the results table and a search field. */
export type ColumnKey = 'customer_number' | PersonField

/** Raw text values of the search form. */
export type SearchValues = Record<ColumnKey, string>

/** Search criteria: only trimmed, non-empty values are included. */
export type SearchCriteria = Partial<Record<ColumnKey, string>>

export type SortDirection = 'asc' | 'desc'

export interface SortState {
  key: ColumnKey
  direction: SortDirection
}
