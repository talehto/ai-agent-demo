/**
 * Client-side filtering, sorting and paging of the search results
 * (requirements.md 5.4). They are applied in this order: filter, sort, page.
 */
import type { ColumnKey, Person, SortState } from './types'

export const PAGE_SIZE = 20

export interface Column {
  key: ColumnKey
  label: string
  numeric: boolean
  sortId: string
  filterId: string
  cellId: (customerNumber: string) => string
}

export const COLUMNS: Column[] = [
  {
    key: 'customer_number',
    label: 'Asiakasnumero',
    numeric: true,
    sortId: 'sort-customer-number',
    filterId: 'filter-customer-number',
    cellId: (nro) => `cell-customer-number-${nro}`,
  },
  {
    key: 'first_name',
    label: 'Etunimi',
    numeric: false,
    sortId: 'sort-first-name',
    filterId: 'filter-first-name',
    cellId: (nro) => `cell-first-name-${nro}`,
  },
  {
    key: 'last_name',
    label: 'Sukunimi',
    numeric: false,
    sortId: 'sort-last-name',
    filterId: 'filter-last-name',
    cellId: (nro) => `cell-last-name-${nro}`,
  },
  {
    key: 'birth_year',
    label: 'Syntymävuosi',
    numeric: true,
    sortId: 'sort-birth-year',
    filterId: 'filter-birth-year',
    cellId: (nro) => `cell-birth-year-${nro}`,
  },
  {
    key: 'city',
    label: 'Paikkakunta',
    numeric: false,
    sortId: 'sort-city',
    filterId: 'filter-city',
    cellId: (nro) => `cell-city-${nro}`,
  },
]

export type Filters = Record<ColumnKey, string>

export const EMPTY_FILTERS: Filters = {
  customer_number: '',
  first_name: '',
  last_name: '',
  birth_year: '',
  city: '',
}

export const DEFAULT_SORT: SortState = { key: 'customer_number', direction: 'asc' }

/** Case-insensitive "contains" match; all filters are combined with AND. */
export function filterPersons(persons: Person[], filters: Filters): Person[] {
  const active = COLUMNS.map((column) => ({
    key: column.key,
    needle: filters[column.key].trim().toLocaleLowerCase('fi'),
  })).filter((filter) => filter.needle !== '')
  if (active.length === 0) return persons
  return persons.filter((person) =>
    active.every(({ key, needle }) => String(person[key]).toLocaleLowerCase('fi').includes(needle)),
  )
}

/** Numbers numerically, texts in Finnish alphabetical order. Returns a new array. */
export function sortPersons(persons: Person[], sort: SortState): Person[] {
  const column = COLUMNS.find((c) => c.key === sort.key) ?? COLUMNS[0]
  const sign = sort.direction === 'asc' ? 1 : -1
  return [...persons].sort((a, b) => {
    const result = column.numeric
      ? Number(a[column.key]) - Number(b[column.key])
      : String(a[column.key]).localeCompare(String(b[column.key]), 'fi')
    return sign * result
  })
}

/** Number of pages; at least 1 so that the indicator reads "Sivu 1 / 1" when empty. */
export function pageCount(rowCount: number): number {
  return Math.max(1, Math.ceil(rowCount / PAGE_SIZE))
}

export function pageRows(persons: Person[], page: number): Person[] {
  const start = (page - 1) * PAGE_SIZE
  return persons.slice(start, start + PAGE_SIZE)
}
