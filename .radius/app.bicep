extension radius

param environment string

@description('Token for the OCI registry used by the image build.')
@secure()
param registryPassword string

@description('Username for the OCI registry used by the image build.')
@secure()
param registryUsername string

resource app 'Radius.Core/applications@2025-08-01-preview' = {
  name: 'todo-list-app'
  properties: {
    environment: environment
  }
}

// Do not change this Secret's name value from 'radius-ghcr-registry-creds'.
// The containerImages recipe looks up registry credentials by that fixed name.
resource registryCreds 'Radius.Security/secrets@2025-08-01-preview' = {
  name: 'radius-ghcr-registry-creds'
  properties: {
    environment: environment
    application: app.id
    codeReference: '.radius/app.bicep#L22'
    data: {
      password: {
        value: registryPassword
      }
      username: {
        value: registryUsername
      }
    }
  }
}

resource todoImage 'Radius.Compute/containerImages@2025-08-01-preview' = {
  name: 'todo-image'
  properties: {
    environment: environment
    application: app.id
    codeReference: 'Dockerfile#L3'
    build: {
      platforms: [
        'linux/amd64'
      ]
      source: 'git::https://github.com/nellshamrell/todo-list-app.git?ref=5a6fbf5caf982f1d928fe6c1c32aa74f1e95e063'
    }
    tag: '5a6fbf5caf98'
  }
  dependsOn: [
    registryCreds
  ]
}

resource todoWeb 'Radius.Compute/containers@2025-08-01-preview' = {
  name: 'todo-web'
  properties: {
    environment: environment
    application: app.id
    codeReference: 'src/index.js#L18'
    containers: {
      web: {
        image: todoImage.properties.imageReference
        ports: {
          http: {
            containerPort: 3000
          }
        }
      }
    }
  }
}
