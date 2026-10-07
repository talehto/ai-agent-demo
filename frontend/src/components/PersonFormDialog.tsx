import { useState, type FormEvent, type ReactNode } from 'react'
import type { Person, PersonField, PersonFormErrors, PersonFormValues, PersonInput } from '../types'
import { validatePerson } from '../validation'

const FORM_FIELDS: { key: PersonField; id: string; errorId: string; label: string }[] = [
  { key: 'first_name', id: 'form-first-name', errorId: 'form-error-first-name', label: 'Etunimi' },
  { key: 'last_name', id: 'form-last-name', errorId: 'form-error-last-name', label: 'Sukunimi' },
  { key: 'birth_year', id: 'form-birth-year', errorId: 'form-error-birth-year', label: 'Syntymävuosi' },
  { key: 'city', id: 'form-city', errorId: 'form-error-city', label: 'Paikkakunta' },
]

interface PersonFormDialogProps {
  /** The person being edited, or null when adding a new person. */
  person: Person | null
  /**
   * Saves the person. Resolves to field errors to show under the fields
   * (backend 422), or null when the dialog needs no field errors.
   */
  onSave: (input: PersonInput) => Promise<PersonFormErrors | null>
  onCancel: () => void
  /** Global messages, shown above the dialog so that they do not cover it. */
  messages: ReactNode
}

function initialValues(person: Person | null): PersonFormValues {
  return {
    first_name: person?.first_name ?? '',
    last_name: person?.last_name ?? '',
    birth_year: person ? String(person.birth_year) : '',
    city: person?.city ?? '',
  }
}

export function PersonFormDialog({ person, onSave, onCancel, messages }: PersonFormDialogProps) {
  const [values, setValues] = useState<PersonFormValues>(() => initialValues(person))
  const [errors, setErrors] = useState<PersonFormErrors>({})
  const [saving, setSaving] = useState(false)

  async function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    const result = validatePerson(values)
    if (!result.valid) {
      setErrors(result.errors)
      return
    }
    setErrors({})
    setSaving(true)
    try {
      const fieldErrors = await onSave(result.input)
      if (fieldErrors) setErrors(fieldErrors)
    } finally {
      setSaving(false)
    }
  }

  return (
    <div className="modal-backdrop">
      {messages}
      <div id="person-form-dialog" className="modal" role="dialog" aria-modal="true" aria-labelledby="person-form-title">
        <h2 id="person-form-title">{person ? 'Muokkaa henkilöä' : 'Lisää henkilö'}</h2>
        <form onSubmit={handleSubmit} noValidate>
          {person && (
            <div className="field">
              <label id="form-customer-number-label" htmlFor="form-customer-number">
                Asiakasnumero
              </label>
              <input id="form-customer-number" type="text" value={person.customer_number} readOnly />
            </div>
          )}
          {FORM_FIELDS.map((field) => (
            <div className="field" key={field.key}>
              <label id={`${field.id}-label`} htmlFor={field.id}>
                {field.label}
              </label>
              <input
                id={field.id}
                type="text"
                value={values[field.key]}
                aria-invalid={errors[field.key] ? true : undefined}
                aria-describedby={errors[field.key] ? field.errorId : undefined}
                onChange={(event) => setValues({ ...values, [field.key]: event.target.value })}
              />
              {errors[field.key] && (
                <div id={field.errorId} className="field-error">
                  {errors[field.key]}
                </div>
              )}
            </div>
          ))}
          <div className="buttons">
            <button id="form-save-button" type="submit" disabled={saving}>
              Tallenna
            </button>
            <button id="form-cancel-button" type="button" onClick={onCancel}>
              Peruuta
            </button>
          </div>
        </form>
      </div>
    </div>
  )
}
