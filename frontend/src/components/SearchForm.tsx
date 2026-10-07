import type { FormEvent } from 'react'
import type { ColumnKey, SearchValues } from '../types'

const SEARCH_FIELDS: { key: ColumnKey; id: string; label: string }[] = [
  { key: 'customer_number', id: 'search-customer-number', label: 'Asiakasnumero' },
  { key: 'first_name', id: 'search-first-name', label: 'Etunimi' },
  { key: 'last_name', id: 'search-last-name', label: 'Sukunimi' },
  { key: 'birth_year', id: 'search-birth-year', label: 'Syntymävuosi' },
  { key: 'city', id: 'search-city', label: 'Paikkakunta' },
]

interface SearchFormProps {
  values: SearchValues
  busy: boolean
  onChange: (key: ColumnKey, value: string) => void
  onSearch: () => void
  onClear: () => void
}

export function SearchForm({ values, busy, onChange, onSearch, onClear }: SearchFormProps) {
  function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    onSearch()
  }

  return (
    <form className="search-form" onSubmit={handleSubmit} noValidate>
      <h2>Haku</h2>
      <div className="search-fields">
        {SEARCH_FIELDS.map((field) => (
          <div className="field" key={field.key}>
            <label id={`${field.id}-label`} htmlFor={field.id}>
              {field.label}
            </label>
            <input
              id={field.id}
              type="text"
              value={values[field.key]}
              onChange={(event) => onChange(field.key, event.target.value)}
            />
          </div>
        ))}
      </div>
      <div className="buttons">
        <button id="search-button" type="submit" disabled={busy}>
          Hae
        </button>
        <button id="search-clear-button" type="button" onClick={onClear}>
          Tyhjennä
        </button>
      </div>
    </form>
  )
}
