import './styles.css'

import { StrictMode } from 'react'
import { createRoot, hydrateRoot } from 'react-dom/client'

import { App } from './App'
import { RouterProvider } from './site/router'

const root = document.getElementById('root')!
const tree = (
  <StrictMode>
    <RouterProvider initial={location.pathname}>
      <App />
    </RouterProvider>
  </StrictMode>
)
// Prerendered pages hydrate; the dev server starts from an empty root.
if (root.firstElementChild) hydrateRoot(root, tree)
else createRoot(root).render(tree)
