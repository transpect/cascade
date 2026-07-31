<?xml version="1.0" encoding="utf-8"?>
<p:declare-step 
  xmlns:p="http://www.w3.org/ns/xproc" 
  xmlns:c="http://www.w3.org/ns/xproc-step"  
  xmlns:cx="http://xmlcalabash.com/ns/extensions" 
  xmlns:xsl="http://www.w3.org/1999/XSL/Transform" 
  xmlns:tr="http://transpect.io"
  xmlns:xs="http://www.w3.org/2001/XMLSchema"
  xmlns:svrl="http://purl.oclc.org/dsdl/svrl" 
  version="3.1"
  name="dtp"
  type="tr:dynamic-transformation-pipeline">
  
  <p:import href="http://transpect.io/cascade/xpl/load-cascaded.xpl"/>
  
  <p:documentation>This encapsulates the dynamic loading of an XSLT stylesheet and an XPL pipeline and execution of the
    pipeline. Dynamic loading means that the most specific (specificity tr: work, series, publisher, common) XSL and XPL
    files will be loaded. The pipeline usually consists of transformations with the same dynamically loaded stylesheet in different
    modes, according to the dynamically loaded pipeline (that consists of tr:xslt-mode steps). The pipeline may have multiple
    documents on the source and result ports. The transformation will be applied to each document in turn. 
    
    Additional input files that will be passed to each transformation may be sent to the additional-input port. They must be 
    wrapped in cx:document with the appropriate port name of the dynamically executed pipeline. Even if you don’t have additional 
    inputs, make sure to always include the additional-inputs port when invoking tr:dynamic-transformation-pipeline. Connect it to
    p:empty by default. Please note the difference between a sequence of source documents (will be transformed one by one) and a
    sequence of additional files (will be available to the dynamically loaded pipeline and will typically be used as additional
    input documents for some of the tr:xslt-mode steps therein, thus making it available via the default collection in each 
    transformation).
    
    There is a limitation that additional inputs are limited to single documents per port. If you have a sequence, you’ll have 
    to wrap it into a custom element before wrapping it in the cx:document.
    
    There is also an options port. You may submit options in a cx:options document with cx:option entries (with name and value
    attributes). These options will be merged with the debug and debug-dir-uri options and passed on to the dynamically loaded
    pipeline. Before preparing a cx:options document, check whether the options can be read in the dynamically invoked pipeline
    from the primary parameter port.
  </p:documentation>
  
  <p:option name="load" xml:id="load">
    <p:documentation>The base name of the .xsl and .xpl files to load, e.g., foo2bar/foo2bar,
      where foo2bar is the name of directories in the customization folders for publisher, series, etc.</p:documentation>
  </p:option>
  <p:option name="fallback-xsl" required="false" 
    select="'http://transpect.io/cascade/xsl/dynamic-transformation-identity-fallback.xsl'">
    <p:documentation>Fallback URI to 'default' stylesheet file. Will be loaded when no customization is available 
      in the customization folders for publisher, series, etc. You have to use the URI located in [code repo]/xmlcatalog/catalog.xml
      together wie the path to the stylesheet. Example (evolve-hub): http://transpect.io/evolve-hub/xsl/evolve-hub.xsl</p:documentation>
  </p:option>
  <p:option name="fallback-xpl" required="false" select="''">
    <p:documentation>Fallback URI to 'default' pipeline file. Leave it empty when no .xpl exists.</p:documentation>
  </p:option>
  <p:option name="debug" required="false" select="'no'"/>
  <p:option name="debug-dir-uri" required="false" select="'debug'"/>
  
  <p:input port="source" sequence="true"/>
  <p:input port="additional-inputs" primary="false" sequence="true">
    <p:empty/>
    <p:documentation>Additional cx:document(s) whose port attribute(s) designate(s) the input port(s) of the dynamically evaluated XProc step</p:documentation>
  </p:input>
  <p:input port="options" sequence="true">
    <p:documentation>Options that will be passed to the pipeline, in a cx:options document</p:documentation>
  </p:input>
  <p:input port="paths"/>
  <p:output port="report" sequence="true">
    <p:documentation>A sequence of either svrl:schematron-report or c:errors documents.</p:documentation>
    <p:pipe port="report" step="iteration"/>
  </p:output>
  <p:output port="result" primary="true" sequence="true">
    <p:documentation>A sequence of documents</p:documentation>
    <p:pipe port="result" step="iteration"/>
  </p:output>
  

  <p:variable name="calabash-eval-multidoc-bug" select="'true'[p:system-property('p:product-name') = 'XML Calabash']">
    <p:documentation>Work around the issue described here: https://lists.w3.org/Archives/Public/xproc-dev/2014Oct/0003.html
    and that keeps us from receiving a report port or other ports from cx:eval.</p:documentation>
  </p:variable>
  
  <p:wrap wrapper="cx:document" match="/*">
    <p:with-input port="source" pipe="source@dtp"/>
  </p:wrap>
  <p:add-attribute name="load-source" attribute-name="port" attribute-value="source" match="/*"/>
  
  <p:sink/>
  
  <p:wrap wrapper="cx:document" match="/*">
    <p:with-input port="source" pipe="paths@dtp"/>
  </p:wrap>
  <p:add-attribute name="parameters" attribute-name="port" attribute-value="parameters" match="/*"/>

  <p:sink/>
  
  <p:xslt name="options" template-name="main">
    <p:with-input port="source">
      <p:pipe step="dtp" port="options"/> 
    </p:with-input>
    <p:with-input port="stylesheet">
      <p:inline>
        <xsl:stylesheet version="3.0">
          <xsl:param name="debug" as="xs:string"/>
          <xsl:param name="debug-dir-uri" as="xs:string"/>
          <xsl:template name="main">
            <cx:options>
              <cx:option name="debug" value="{$debug}"/>
              <cx:option name="debug-dir-uri" value="{$debug-dir-uri}"/>
              <xsl:sequence select="collection()/cx:options/cx:option"/>
            </cx:options>
          </xsl:template>
        </xsl:stylesheet>
      </p:inline>
    </p:with-input>
  </p:xslt>
  
  <p:sink/>
  
  <tr:load-cascaded>
    <p:with-option name="filename" select="concat($load, '.xsl')"/>
    <p:with-option name="fallback" select="$fallback-xsl"/>
      <p:with-input port="paths" pipe="result@parameters">
    </p:with-input>
    <p:with-option name="debug" select="$debug"/>
    <p:with-option name="debug-dir-uri" select="$debug-dir-uri"/>
  </tr:load-cascaded>
  
  <p:wrap wrapper="cx:document" match="/*"/>
  <p:add-attribute name="load-stylesheet" attribute-name="port" attribute-value="stylesheet" match="/*"/>

  <p:sink/>
  
  <tr:load-cascaded name="pipeline">
    <p:with-option name="filename" select="concat($load, '.xpl')"/>
    <p:with-option name="fallback" select="$fallback-xpl"/>
    <p:with-option name="debug" select="$debug"/>
    <!--<p:with-input port="paths">
      <p:empty/>
    </p:with-input>-->
    <p:with-input port="paths" pipe="result@parameters"/>
    <p:with-option name="debug-dir-uri" select="$debug-dir-uri"/>
  </tr:load-cascaded>
  
  <p:sink/>
  
<!--  build a pipeline that offers a p:run call with all neccessary input ports and options -->
  <p:xslt name="build-run-step" template-name="main">
    <p:with-input port="source">
      <p:pipe port="result" step="load-stylesheet"/>
      <p:pipe port="additional-inputs" step="dtp"/>
      <p:pipe port="result" step="pipeline"/>
      <p:pipe port="result" step="options"/>
      <p:pipe port="result" step="parameters"/>
    </p:with-input>
    <p:with-input port="stylesheet">
      <p:document href="../xsl/build-run-step.xsl"/>
    </p:with-input>
  </p:xslt>
  
  <tr:store-debug pipeline-step="prun_exec-input/dynamic-run" extension="xpl">
    <p:with-input port="source">
      <p:pipe port="result" step="build-run-step"/>
    </p:with-input>
    <p:with-option name="base-uri" select="$debug-dir-uri"><p:empty/></p:with-option>
    <p:with-option name="active" select="$debug"><p:empty/></p:with-option>
  </tr:store-debug>
  
  <p:try name="validate-run-step" cx:depends-on="store-run-step">
    <p:group>
      <!--<p:validate-with-relax-ng  assert-valid="true">
        <p:with-input port="schema">
          <p:document href="https://spec.xproc.org/master/head/xproc-30.rng"/>
        </p:with-input>
        <p:with-input port="source" select="/*">
          <p:pipe port="result" step="build-run-step"/>
        </p:with-input>
      </p:validate-with-relax-ng>-->
      
      <p:sink/>
    </p:group>
    <p:catch name="failed">
      <!--      <p:message select="{resolve-uri('dynamic-transformation-pipeline.error.xml', concat('file://',$debug-dir-uri))}"/>-->
      <p:message>
        <p:with-option name="select" select="concat('Build-p-run-step: Invalid dynamic transformation pipeline (or no pipeline present): ', base-uri(/*),
          '&#xa;Please look for error messages in ', resolve-uri('dynamic-transformation-pipeline.build-p-run.error.xml', $debug-dir-uri))">
          <p:pipe port="result" step="build-run-step"/>
        </p:with-option>
      </p:message>
      <p:store>
        <p:with-option name="href" select="resolve-uri('dynamic-transformation-pipeline.build-p-run.error.xml', $debug-dir-uri)"/>
        <p:with-input port="source">
          <p:pipe step="failed" port="error"/>  
        </p:with-input>
      </p:store>
      <p:store>
        <p:with-option name="href" select="resolve-uri(concat('dynamic-transformation-pipeline.build-p-run.error_', replace(base-uri(/*), '^.+/', '')), $debug-dir-uri)">
          <p:pipe port="result" step="build-run-step"/>
        </p:with-option>
        <p:with-input port="source">
          <p:pipe port="result" step="build-run-step"/>  
        </p:with-input>
      </p:store>
      <!--<p:message select="'FFFFFFFFFFFFFFFFF', {serialize(/*)}">
        <p:with-input>
          <p:pipe step="failed" port="error"/>
        </p:with-input>
      </p:message>-->
      <p:sink/>
    </p:catch>
  </p:try>
  
  <p:try name="validate-pipeline">
    <p:group>
      <p:run name="eval">
        <p:with-input pipe="result@build-run-step" select="/p:declare-step"/>
        <p:run-input port="source">
          <p:pipe port="result" step="load-source"/>
          <p:pipe port="result" step="load-stylesheet"/>
          <p:pipe port="additional-inputs" step="dtp"/>
        </p:run-input>
        <p:output port="result"/>
      </p:run>
      <!--<p:validate-with-relax-ng  assert-valid="true">
        <p:with-input port="schema">
          <p:document href="https://spec.xproc.org/master/head/xproc-30.rng"/>
        </p:with-input>
        <p:with-input port="source">
          <p:pipe port="result" step="pipeline"/>
        </p:with-input>
      </p:validate-with-relax-ng>-->
      <p:sink/>
    </p:group>
    <p:catch name="failed">
<!--      <p:message select="{resolve-uri('dynamic-transformation-pipeline.error.xml', concat('file://',$debug-dir-uri))}"/>-->
      <p:message>
        <p:with-option name="select" select="concat('Invalid dynamic transformation pipeline (or no pipeline present): ', base-uri(/*),
          '&#xa;Please look for error messages in ', resolve-uri('dynamic-transformation-pipeline.error.xml', $debug-dir-uri))">
          <p:pipe port="result" step="pipeline"/>
        </p:with-option>
      </p:message>
      <p:store>
        <p:with-option name="href" select="resolve-uri('dynamic-transformation-pipeline.error.xml', $debug-dir-uri)"/>
        <p:with-input port="source">
          <p:pipe step="failed" port="error"/>  
        </p:with-input>
      </p:store>
      <p:store>
        <p:with-option name="href" select="resolve-uri(concat('dynamic-transformation-pipeline.error_', replace(base-uri(/*), '^.+/', '')), $debug-dir-uri)">
          <p:pipe step="pipeline" port="result"/>           
        </p:with-option>
        <p:with-input port="source">
          <p:pipe step="pipeline" port="result"/>  
        </p:with-input>
      </p:store>
      <p:sink/>
    </p:catch>
  </p:try>

  <p:for-each name="iteration">
    <p:output port="result" primary="true" sequence="true" pipe="result@unwrap-result"/>
    <p:output port="report" sequence="true" pipe="result@unwrap-report" />
    <p:with-input pipe="source@dtp"/>
    <p:wrap wrapper="cx:document" match="/*">
      <p:with-input port="source" pipe="current@iteration"/>
    </p:wrap>
    <p:add-attribute name="source" attribute-name="port" attribute-value="source" match="/*"/>
    
    <p:sink/>
    
    <tr:store-debug pipeline-step="prun_exec-input/pipeline" extension="xml">
      <p:with-input port="source" pipe="result@pipeline">
      </p:with-input>
      <p:with-option name="base-uri" select="$debug-dir-uri"><p:empty/></p:with-option>
      <p:with-option name="active" select="$debug"><p:empty/></p:with-option>
    </tr:store-debug>
    
    <p:sink/>
    
    <tr:store-debug pipeline-step="prun_exec-input/stylesheet" extension="xml">
      <p:with-input port="source">
                <p:pipe port="result" step="load-stylesheet"/>
      </p:with-input>
      <p:with-option name="base-uri" select="$debug-dir-uri"><p:empty/></p:with-option>
      <p:with-option name="active" select="$debug"><p:empty/></p:with-option>
    </tr:store-debug>
    
    <p:sink/>
    
    <tr:store-debug pipeline-step="prun_exec-input/parameters" extension="xml">
      <p:with-input port="source">
        <p:pipe port="result" step="parameters"/>
      </p:with-input>
      <p:with-option name="base-uri" select="$debug-dir-uri"><p:empty/></p:with-option>
      <p:with-option name="active" select="$debug"><p:empty/></p:with-option>
    </tr:store-debug>
    
    <p:sink/>
    
    <tr:store-debug pipeline-step="prun_exec-input/additional-inputs" extension="xml">
      <p:with-input port="source">
        <p:pipe port="additional-inputs" step="dtp"/>
      </p:with-input>
      <p:with-option name="base-uri" select="$debug-dir-uri"><p:empty/></p:with-option>
      <p:with-option name="active" select="$debug"><p:empty/></p:with-option>
    </tr:store-debug>
    
    <p:sink/>

    <tr:store-debug pipeline-step="prun_exec-input/options" extension="xml">
      <p:with-input port="source">
        <p:pipe port="result" step="options"/>
      </p:with-input>
      <p:with-option name="base-uri" select="$debug-dir-uri"><p:empty/></p:with-option>
      <p:with-option name="active" select="$debug"><p:empty/></p:with-option>
    </tr:store-debug>
    
    <p:sink/>
    
    <tr:store-debug pipeline-step="prun_exec-input/source" extension="xml">
      <p:with-input port="source">
        <p:pipe port="result" step="source"/>
      </p:with-input>
      <p:with-option name="base-uri" select="$debug-dir-uri"><p:empty/></p:with-option>
      <p:with-option name="active" select="$debug"><p:empty/></p:with-option>
    </tr:store-debug>
    
    <p:sink/>
<!--    use this to get a debug stored dynamic-run.xpl, because it wont be created while p:run[name='eval'] exists, even when the dependency is cleared up -->
    <!--<p:identity name="eval">
      <p:with-input port="source">
        <p:inline>
          <bogo></bogo>
        </p:inline>
      </p:with-input>
    </p:identity>-->
    
    <p:run name="eval">
      <p:with-input pipe="result@build-run-step" select="/p:declare-step"/>
      <p:run-input port="source">
        <p:pipe port="result" step="load-source"/>
        <p:pipe port="result" step="load-stylesheet"/>
        <p:pipe port="paths" step="dtp"/>
        <p:pipe port="additional-inputs" step="dtp"/>
      </p:run-input>
      <p:output port="result"/>
    </p:run>
    
    <tr:store-debug pipeline-step="prun_exec-input/result" extension="xml">
      <p:with-option name="base-uri" select="$debug-dir-uri"><p:empty/></p:with-option>
      <p:with-option name="active" select="$debug"><p:empty/></p:with-option>
    </tr:store-debug>
    
<!--    maybe handle primary result and secondary output ports differently, for now route everything that is not a report to the primary result output port -->
    <p:unwrap match="/cx:document[not(matches(@port, '^dynamic-port-report'))]" name="unwrap-result"/>
    
    <p:sink/>
    
<!--    assumption: regard all dynamically generated output ports with substring "report" as report output ports -->
    <p:unwrap name="unwrap-report" match="/cx:document[matches(@port, '^dynamic-port-.*?report.*?')]">
      <p:with-input port="source" pipe="result@eval"/>
    </p:unwrap>
    
    <p:sink/>
    
    
  </p:for-each>
    
</p:declare-step>