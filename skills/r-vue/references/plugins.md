# Vue Plugin Best Practices

A plugin is an object with `install(app, options)` or a function with that signature. Inside `install`, register through the app: `app.provide()` for services and config, `app.component()`, `app.directive()`, and `app.config.globalProperties` only sparingly. Creating a service without registering it does nothing.

Type the options with `Plugin<[Options]>`, provide under symbol keys (string keys like `'http'` or `'config'` collide), and give consumers a composable that fails fast:

```ts
import type { InjectionKey, Plugin } from 'vue'

export interface ApiClient { get<T>(path: string): Promise<T> }
export const apiKey: InjectionKey<ApiClient> = Symbol('api')

export const apiPlugin: Plugin<[{ baseUrl: string }]> = {
  install(app, { baseUrl }) {
    app.provide(apiKey, createApiClient(baseUrl))
  },
}

export function useApi(): ApiClient {
  const api = inject(apiKey)
  if (!api) throw new Error('apiPlugin not installed. Call app.use(apiPlugin, ...).')
  return api
}
```

Anything added to `globalProperties` needs a `ComponentCustomProperties` augmentation to be typed in templates.
