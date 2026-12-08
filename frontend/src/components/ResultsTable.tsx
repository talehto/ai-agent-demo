import type { ColumnKey, Person, SortState } from '../types'
import { COLUMNS, type Filters } from '../table'
import { currentYear, isEditable } from '../ageRule'

interface ResultsTableProps {
  /** Rows of the current page, already filtered and sorted. */
  rows: Person[]
  /** Number of results after filtering. */
  filteredCount: number
  filters: Filters
  sort: SortState
  page: number
  totalPages: number
  onFilterChange: (key: ColumnKey, value: string) => void
  onSort: (key: ColumnKey) => void
  onPageChange: (page: number) => void
  onEdit: (person: Person) => void
  onDelete: (person: Person) => void
}

function countText(count: number): string {
  return count === 1 ? '1 tulos' : `${count} tulosta`
}

export function ResultsTable({
  rows,
  filteredCount,
  filters,
  sort,
  page,
  totalPages,
  onFilterChange,
  onSort,
  onPageChange,
  onEdit,
  onDelete,
}: ResultsTableProps) {
  const year = currentYear()
  return (
    <section className="results">
      <p id="results-count" className="results-count">
        {countText(filteredCount)}
      </p>
      <div className="table-wrapper">
        <table id="results-table">
          <thead>
            <tr>
              {COLUMNS.map((column) => {
                const active = sort.key === column.key
                const ariaSort = active ? (sort.direction === 'asc' ? 'ascending' : 'descending') : 'none'
                return (
                  <th key={column.key} aria-sort={ariaSort}>
                    <button id={column.sortId} type="button" className="sort-button" onClick={() => onSort(column.key)}>
                      {column.label}
                      {active && <span className="sort-indicator">{sort.direction === 'asc' ? ' ▲' : ' ▼'}</span>}
                    </button>
                  </th>
                )
              })}
              <th>Toiminnot</th>
            </tr>
            <tr className="filter-row">
              {COLUMNS.map((column) => (
                <th key={column.key}>
                  <input
                    id={column.filterId}
                    type="text"
                    aria-label={`Suodata: ${column.label}`}
                    placeholder="Suodata"
                    value={filters[column.key]}
                    onChange={(event) => onFilterChange(column.key, event.target.value)}
                  />
                </th>
              ))}
              <th />
            </tr>
          </thead>
          <tbody>
            {rows.map((person) => {
              const nro = person.customer_number
              // Rows of persons aged 65 or older are dimmed and have no edit
              // button (requirements.md 5.4 and 5.5.1).
              const editable = isEditable(person, year)
              return (
                <tr
                  key={nro}
                  id={`person-row-${nro}`}
                  data-editable={editable ? 'true' : 'false'}
                  className={editable ? undefined : 'not-editable'}
                >
                  {COLUMNS.map((column) => (
                    <td key={column.key} id={column.cellId(nro)}>
                      {person[column.key]}
                    </td>
                  ))}
                  <td className="actions">
                    {editable && (
                      <button id={`edit-button-${nro}`} type="button" onClick={() => onEdit(person)}>
                        Muokkaa
                      </button>
                    )}
                    <button id={`delete-button-${nro}`} type="button" className="danger" onClick={() => onDelete(person)}>
                      Poista
                    </button>
                  </td>
                </tr>
              )
            })}
          </tbody>
        </table>
      </div>
      <div className="pagination">
        <button id="page-prev-button" type="button" disabled={page <= 1} onClick={() => onPageChange(page - 1)}>
          Edellinen
        </button>
        <span id="page-info">
          Sivu {page} / {totalPages}
        </span>
        <button
          id="page-next-button"
          type="button"
          disabled={page >= totalPages}
          onClick={() => onPageChange(page + 1)}
        >
          Seuraava
        </button>
      </div>
    </section>
  )
}
