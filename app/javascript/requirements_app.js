import React, { useState } from "react"
import { createRoot } from "react-dom/client"

const h = React.createElement

const initialForm = {
  sex: "female",
  age: "",
  height: "",
  weight: ""
}

function RequirementsApp({ endpoint, initialValues }) {
  const [form, setForm] = useState(() => ({
    ...initialForm,
    ...initialValues
  }))
  const [result, setResult] = useState(null)
  const [error, setError] = useState("")
  const [isSubmitting, setIsSubmitting] = useState(false)

  function updateField(event) {
    setForm({
      ...form,
      [event.target.name]: event.target.value
    })
  }

  async function calculateRequirements(event) {
    event.preventDefault()
    setIsSubmitting(true)
    setError("")

    const response = await fetch(endpoint, {
      method: "POST",
      headers: {
        "Accept": "application/json",
        "Content-Type": "application/json",
        "X-CSRF-Token": csrfToken()
      },
      body: JSON.stringify({ requirement: form })
    })

    const data = await response.json()
    setIsSubmitting(false)

    if (response.ok) {
      setResult(data)
    } else {
      setResult(null)
      setError(data.errors.join(", "))
    }
  }

  function startOver() {
    setResult(null)
    setError("")
  }

  if (result) {
    return h(RequirementsResult, { result: result, onStartOver: startOver })
  }

  return h("section", { className: "form-panel" },
    h("h1", null, "Daily vitamin and mineral requirements"),
    error ? h("p", { className: "alert" }, error) : null,
    h("form", { className: "requirement-form", onSubmit: calculateRequirements },
      h(Field, { label: "Sex" },
        h("select", { name: "sex", value: form.sex, onChange: updateField },
          h("option", { value: "female" }, "Female"),
          h("option", { value: "male" }, "Male")
        )
      ),
      h(Field, { label: "Age" },
        h("input", { name: "age", type: "number", min: "9", required: true, value: form.age, onChange: updateField })
      ),
      h(Field, { label: "Height" },
        h("input", { name: "height", type: "text", placeholder: "5 ft 8 in", value: form.height, onChange: updateField })
      ),
      h(Field, { label: "Weight" },
        h("input", { name: "weight", type: "text", placeholder: "150 lb", value: form.weight, onChange: updateField })
      ),
      h("button", { type: "submit", disabled: isSubmitting }, isSubmitting ? "Calculating..." : "Calculate requirements")
    )
  )
}

function Field({ label, children }) {
  return h("label", { className: "field" },
    h("span", null, label),
    children
  )
}

function RequirementsResult({ result, onStartOver }) {
  return h("section", { className: "results-panel" },
    h("div", { className: "results-header" },
      h("div", null,
        h("h1", null, "Daily requirements"),
        h("p", null, `${capitalize(result.sex)}, age ${result.age} (${result.age_range})`)
      ),
      h("button", { type: "button", className: "secondary-action", onClick: onStartOver }, "Start over")
    ),
    h("dl", { className: "input-summary" },
      h("div", null,
        h("dt", null, "Height"),
        h("dd", null, result.height || "Not provided")
      ),
      h("div", null,
        h("dt", null, "Weight"),
        h("dd", null, result.weight || "Not provided")
      )
    ),
    h("table", null,
      h("thead", null,
        h("tr", null,
          h("th", null, "Nutrient"),
          h("th", null, "Amount"),
          h("th", null, "Reference")
        )
      ),
      h("tbody", null,
        result.requirements.map((requirement) => h("tr", { key: requirement.name },
          h("td", null, requirement.name),
          h("td", null, `${formatAmount(requirement.amount)} ${requirement.unit}`),
          h("td", null, requirement.reference)
        ))
      )
    )
  )
}

function csrfToken() {
  const element = document.querySelector("meta[name='csrf-token']")
  return element ? element.content : ""
}

function capitalize(value) {
  return value.charAt(0).toUpperCase() + value.slice(1)
}

function formatAmount(value) {
  return new Intl.NumberFormat("en-US").format(value)
}

document.addEventListener("turbo:load", () => {
  const element = document.getElementById("requirements-app")
  if (!element || element.dataset.reactMounted) return

  element.dataset.reactMounted = "true"
  createRoot(element).render(h(RequirementsApp, {
    endpoint: element.dataset.endpoint,
    initialValues: parseInitialValues(element.dataset.initialForm)
  }))
})

function parseInitialValues(value) {
  if (!value) return {}

  try {
    return JSON.parse(value)
  } catch (_error) {
    return {}
  }
}
