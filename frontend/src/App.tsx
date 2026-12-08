import { useMemo, useRef, useState } from 'react'
import { ApiError, UNEXPECTED_ERROR_MESSAGE, createPerson, deletePerson, searchPersons, updatePerson } from './api'
import { DeleteConfirmDialog } from './components/DeleteConfirmDialog'
import { Messages, type GlobalError, type InfoMessage } from './components/Messages'
import { PersonFormDialog } from './components/PersonFormDialog'
import { ResultsTable } from './components/ResultsTable'
import { SearchForm } from './components/SearchForm'
import {
  DEFAULT_SORT,
  EMPTY_FILTERS,
  filterPersons,
  pageCount,
  pageRows,
  sortPersons,
  type Filters,
} from './table'
import type {
  ColumnKey,
  Person,
  PersonField,
  PersonFormErrors,
  PersonInput,
  SearchCriteria,
  SearchValues,
  SortState,
} from './types'

const EMPTY_SEARCH: SearchValues = {
  customer_number: '',
  first_name: '',
  last_name: '',
  birth_year: '',
  city: '',
}

const PERSON_FIELDS: PersonField[] = ['first_name', 'last_name', 'birth_year', 'city']

/** Trimmed, non-empty search values, or null when no criterion was given. */
function toCriteria(values: SearchValues): SearchCriteria | null {
  const criteria: SearchCriteria = {}
  for (const [key, value] of Object.entries(values) as [ColumnKey, string][]) {
    const trimmed = value.trim()
    if (trimmed) criteria[key] = trimmed
  }
  return Object.keys(criteria).length > 0 ? criteria : null
}

function toGlobalError(error: unknown): GlobalError {
  if (error instanceof ApiError) {
    // An invalid search (HTTP 400) shows only the backend message (requirements.md 5.8).
    // The field details are shown only for a field error that the form could not
    // show under a field (HTTP 422).
    return { message: error.message, fields: error.status === 422 ? error.fields : [] }
  }
  return { message: UNEXPECTED_ERROR_MESSAGE, fields: [] }
}

/** Backend 422 field errors keyed by form field, or null if none match a form field. */
function toFormErrors(error: ApiError): PersonFormErrors | null {
  const errors: PersonFormErrors = {}
  for (const item of error.fields) {
    const field = PERSON_FIELDS.find((f) => f === item.field)
    if (field && !errors[field]) errors[field] = item.message
  }
  return Object.keys(errors).length > 0 ? errors : null
}

export default function App() {
  const [searchValues, setSearchValues] = useState<SearchValues>(EMPTY_SEARCH)
  // null: no table (initial state, cleared or empty search).
  const [results, setResults] = useState<Person[] | null>(null)
  // True while the latest search request is in progress.
  const [searching, setSearching] = useState(false)
  const [filters, setFilters] = useState<Filters>(EMPTY_FILTERS)
  // null: the default order (customer number ascending), not chosen by the user.
  const [sort, setSort] = useState<SortState | null>(null)
  const [page, setPage] = useState(1)
  const [error, setError] = useState<GlobalError | null>(null)
  const [info, setInfo] = useState<InfoMessage | null>(null)
  // undefined: closed, null: add a new person, Person: edit that person.
  const [formPerson, setFormPerson] = useState<Person | null | undefined>(undefined)
  const [deleteTarget, setDeleteTarget] = useState<Person | null>(null)
  // The criteria of the latest requested search (also while it is in progress).
  // The list is refreshed with these after every change (requirements.md 5.7).
  const currentSearch = useRef<SearchCriteria | null>(null)
  // True while a new search (Hae) has not completed yet. A refresh that
  // supersedes it completes it instead.
  const newSearchPending = useRef(false)
  // Only the response of the latest search request is shown.
  const searchSeq = useRef(0)

  // Filter, then sort, then page (requirements.md 5.4).
  const filtered = useMemo(() => filterPersons(results ?? [], filters), [results, filters])
  const effectiveSort = sort ?? DEFAULT_SORT
  const sorted = useMemo(() => sortPersons(filtered, effectiveSort), [filtered, effectiveSort])
  const totalPages = pageCount(sorted.length)
  const currentPage = Math.min(page, totalPages)
  const rows = pageRows(sorted, currentPage)

  /**
   * Run a search request. Only the latest request updates the view, and the
   * searching state always ends when the latest request completes. Returns
   * true when this request was the latest one and succeeded.
   */
  async function runSearch(criteria: SearchCriteria): Promise<boolean> {
    const seq = ++searchSeq.current
    setSearching(true)
    try {
      const persons = await searchPersons(criteria)
      if (seq !== searchSeq.current) return false
      setResults(persons)
      if (newSearchPending.current) {
        // A new search starts from the first page.
        setPage(1)
      } else {
        // A refresh keeps filters and sorting. If the current page no longer
        // exists, go to the last page.
        setPage((current) => Math.min(current, pageCount(filterPersons(persons, filters).length)))
      }
      newSearchPending.current = false
      return true
    } catch (err) {
      if (seq !== searchSeq.current) return false
      if (newSearchPending.current) {
        // A failed new search has no results.
        currentSearch.current = null
        setResults(null)
      }
      newSearchPending.current = false
      setError(toGlobalError(err))
      return false
    } finally {
      if (seq === searchSeq.current) setSearching(false)
    }
  }

  async function handleSearch() {
    const criteria = toCriteria(searchValues)
    if (!criteria) {
      searchSeq.current++
      currentSearch.current = null
      newSearchPending.current = false
      setResults(null)
      setSearching(false)
      setInfo({ kind: 'text', text: 'Anna vähintään yksi hakuehto.' })
      return
    }
    currentSearch.current = criteria
    newSearchPending.current = true
    setInfo(null)
    // A successful search is a successful action: it clears the global error.
    if (await runSearch(criteria)) setError(null)
  }

  /** Re-run the latest requested search with the same criteria (requirements.md 5.7). Never throws. */
  async function refreshResults() {
    if (!currentSearch.current) return
    await runSearch(currentSearch.current)
  }

  function handleClear() {
    searchSeq.current++
    currentSearch.current = null
    newSearchPending.current = false
    setSearchValues(EMPTY_SEARCH)
    setResults(null)
    setSearching(false)
    setFilters(EMPTY_FILTERS)
    setSort(null)
    setPage(1)
    setInfo(null)
  }

  async function handleSave(input: PersonInput): Promise<PersonFormErrors | null> {
    const editing = formPerson ?? null
    try {
      if (editing) {
        await updatePerson(editing.customer_number, input)
        setInfo(null)
      } else {
        const created = await createPerson(input)
        setInfo({ kind: 'created', customerNumber: created.customer_number })
      }
      setError(null)
      setFormPerson(undefined)
      await refreshResults()
      return null
    } catch (err) {
      if (err instanceof ApiError && err.status === 422) {
        const fieldErrors = toFormErrors(err)
        if (fieldErrors) return fieldErrors
      }
      setError(toGlobalError(err))
      if (err instanceof ApiError && (err.status === 404 || err.status === 403)) {
        // 404: the person was deleted meanwhile. 403: the person is aged 65 or
        // older and cannot be edited (requirements.md 5.5.1). In both cases close
        // the dialog and refresh the list (requirements.md 5.8).
        setFormPerson(undefined)
        await refreshResults()
      }
      // Otherwise (network or server error) the dialog stays open with its values.
      return null
    }
  }

  async function handleDeleteConfirm() {
    if (!deleteTarget) return
    try {
      await deletePerson(deleteTarget.customer_number)
      setError(null)
      setInfo(null)
      setDeleteTarget(null)
      await refreshResults()
    } catch (err) {
      setError(toGlobalError(err))
      if (err instanceof ApiError && err.status === 404) {
        setDeleteTarget(null)
        await refreshResults()
      }
    }
  }

  function handleSort(key: ColumnKey) {
    // The first click on a column sorts ascending, also on the customer number
    // column of the default order. Only a click on the user's chosen column
    // toggles the direction (requirements.md 5.4).
    setSort((current) =>
      current?.key === key
        ? { key, direction: current.direction === 'asc' ? 'desc' : 'asc' }
        : { key, direction: 'asc' },
    )
    setPage(1)
  }

  function handleFilterChange(key: ColumnKey, value: string) {
    setFilters((current) => ({ ...current, [key]: value }))
    setPage(1)
  }

  // The global messages are rendered once: above an open dialog (so that they
  // stay visible without covering it), otherwise in the page layout.
  const dialogOpen = formPerson !== undefined || deleteTarget !== null
  const messages = <Messages error={error} info={info} onCloseError={() => setError(null)} />

  return (
    <main className="app">
      <h1>Asiakasrekisteri</h1>

      <SearchForm
        values={searchValues}
        busy={searching}
        onChange={(key, value) => setSearchValues((current) => ({ ...current, [key]: value }))}
        onSearch={handleSearch}
        onClear={handleClear}
      />

      <div className="toolbar">
        <button id="add-person-button" type="button" onClick={() => setFormPerson(null)}>
          Lisää henkilö
        </button>
      </div>

      {!dialogOpen && messages}

      {results !== null && results.length === 0 && (
        <p id="no-results-message" className="no-results">
          Ei hakutuloksia.
        </p>
      )}
      {results !== null && results.length > 0 && (
        <ResultsTable
          rows={rows}
          filteredCount={sorted.length}
          filters={filters}
          sort={effectiveSort}
          page={currentPage}
          totalPages={totalPages}
          onFilterChange={handleFilterChange}
          onSort={handleSort}
          onPageChange={setPage}
          onEdit={(person) => setFormPerson(person)}
          onDelete={(person) => setDeleteTarget(person)}
        />
      )}

      {formPerson !== undefined && (
        <PersonFormDialog
          key={formPerson?.customer_number ?? 'new'}
          person={formPerson}
          onSave={handleSave}
          onCancel={() => setFormPerson(undefined)}
          messages={messages}
        />
      )}
      {deleteTarget && (
        <DeleteConfirmDialog
          person={deleteTarget}
          onConfirm={handleDeleteConfirm}
          onCancel={() => setDeleteTarget(null)}
          messages={messages}
        />
      )}
    </main>
  )
}
