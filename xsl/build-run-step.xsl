<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
  xmlns:xs="http://www.w3.org/2001/XMLSchema"
  xmlns:p="http://www.w3.org/ns/xproc" 
  xmlns:c="http://www.w3.org/ns/xproc-step"  
  xmlns:cx="http://xmlcalabash.com/ns/extensions" 
  version="3.0">
  
  <xsl:mode on-no-match="shallow-copy"/>
<!--  route inputs(e.g. source,additional inputs, parameters) coming from static p:run input port=source-->
<!--  route each cx:options/cx:option from to p:run-option -->
  <xsl:variable name="pipeline" select="collection()/p:declare-step" as="element()"/>
  <xsl:variable name="options" select="collection()/cx:options" as="element()?"/>
 <!-- <xsl:variable name="inputs" select="collection()/cx:document[@port = 'additional-inputs']" as="element()*"/>
  <xsl:variable name="parameters" select="collection()/cx:document[@port = 'parameters']" as="element()*"/>
 --> 
  <xsl:template name="main">
    <p:declare-step name="dynamic-run" version="3.0" xml:base="file:///tmp/dynamic-run.xpl">
      <p:input port="source" sequence="true"/>
      <xsl:if test="$pipeline/p:output">
        <p:output port="result" sequence="true">
          <xsl:for-each select="$pipeline/p:output">
            <p:pipe port="result" step="dynamic-port-{current()/@port}"/>
          </xsl:for-each>
        </p:output>
      </xsl:if>
      <p:run name="actual-run">
<!--        TODO: figure out why theres a null pointer exception when using actual pipe instead of href-->
<!--        <p:with-input pipe="source@dynamic-run" select="/p:declare-step"/>-->
        <p:with-input href="{base-uri($pipeline)}"/>
        <!--<p:with-input>
          <p:inline>
            <xsl:sequence select="$pipeline"/>
          </p:inline>
        </p:with-input>-->
        <xsl:for-each select="$pipeline/p:input">
          <p:run-input port="{current()/@port}" pipe="source@dynamic-run" select="/cx:document[@port='{current()/@port}']/*">
            <xsl:apply-templates select="current()/@primary"/>
          </p:run-input>
        </xsl:for-each>
        <xsl:for-each select="$pipeline/p:output">
          <p:output port="{current()/@port}"/>
        </xsl:for-each>
        <xsl:for-each select="$options/cx:option">
          <p:run-option name="{current()/@name}" select="'{current()/@value}'"/>
        </xsl:for-each>
      </p:run>
      
      <xsl:for-each select="$pipeline/p:output">
        <p:wrap wrapper="cx:document" match="/*">
          <p:with-input port="source" pipe="{current()/@port}@actual-run"/>
        </p:wrap>
        <p:add-attribute name="dynamic-port-{current()/@port}" attribute-name="port" attribute-value="{current()/@port}" match="/*"/>
        <p:sink name="build-run-sink-port-{current()/@port}"/>
      </xsl:for-each>
    </p:declare-step>
  </xsl:template>
  
</xsl:stylesheet>