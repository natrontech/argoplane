# @argoplane/shared

React components, design tokens and tab registration for [ArgoPlane](https://github.com/natrontech/argoplane) extensions. Use it to build an extension in your own repository that shows up in the same "ArgoPlane" tab as the built-in ones.

```sh
npm install @argoplane/shared
```

```tsx
import * as React from 'react';
import { registerArgoPlaneResourceTab, StatusBadge } from '@argoplane/shared';

const WidgetTab: React.FC<{ resource: any; application: any }> = ({ resource }) => (
  <StatusBadge status="healthy" label={resource.metadata.name} />
);

registerArgoPlaneResourceTab('example.io', 'Widget', {
  id: 'widget',
  title: 'Widget',
  icon: 'fa-cube',
  component: WidgetTab,
});
```

`registerArgoPlaneView` does the same for a tab in the application view. ArgoPlane's own UI bundle has to be installed: it renders the tab.

The package is ES modules for a bundler (webpack, Vite). ArgoCD provides React, so mark it as external:

```js
externals: { react: 'React', 'react-dom': 'ReactDOM', 'react/jsx-runtime': 'ReactJSXRuntime' }
```

Versions follow the ArgoPlane releases. Docs: [UI extensions](https://natrontech.github.io/argoplane/developing/ui-extensions), [installing an extension with the Helm chart](https://natrontech.github.io/argoplane/deployment#adding-a-new-extension).
