/// The `aero` command-line tool, as a library so it can be tested and embedded.
library;

export 'src/cli.dart' show runAero, AeroIO;
export 'src/project.dart' show AeroConfig, AeroProject, ProjectException;
export 'src/registry.dart' show Registry, RegistryItem, RegistryFile, RegistryException;
export 'src/installer.dart' show InstallPlan, PlannedFile, PlanAction, planInstall, applyPlan, undeclaredShaders;
