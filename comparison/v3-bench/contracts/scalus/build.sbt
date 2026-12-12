ThisBuild / scalaVersion := "3.3.9"
ThisBuild / organization := "org.scalus"

lazy val v3bench = (project in file(".")).settings(
  name := "v3-bench-scalus",
  version := "0.1.0",
  libraryDependencies += "org.scalus" %% "scalus" % "1.5.0",
  addCompilerPlugin("org.scalus" % "scalus-plugin_3.3.9" % "1.5.0"),
  Compile / run / fork := true
)
