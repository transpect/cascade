<?xml version="1.0" encoding="utf-8"?>
<p:declare-step xmlns:p="http://www.w3.org/ns/xproc" 
  xmlns:c="http://www.w3.org/ns/xproc-step"  
  xmlns:cx="http://xmlcalabash.com/ns/extensions" 
  xmlns:tr="http://transpect.io"
  xmlns:map="http://www.w3.org/2005/xpath-functions/map"
  version="3.0"
  name="paths"
  type="tr:paths">
  
  <p:documentation xmlns="http://www.w3.org/1999/xhtml">
    This step provides the transpect cascade paths document for a given filename. 
    The filename is passed with the <code>file</code> option. 
    
    The step takes two inputs. First, the step expects a transpect clades 
    configuration. Clades are a hierarchical structure of configuration layers. 
    These layers are typically represented as directories on the filesystem, where 
    transpect steps search for overrides. Second, the step takes an XSLT stylesheet. The 
    stylesheet imports the <code>paths.xsl</code> and is used to override some of its functions, especially for
    detecting clades based upon file names or other strings.
    
    A RelaxNG schema for the clades configuration is here: <code>../schema/cascade.rng</code>.
  </p:documentation>
  <p:import href="http://transpect.io/xproc-util/store-debug/xpl/store-debug.xpl" />
<!--  <p:import href="http://transpect.io/xproc-util/simple-progress-msg/xpl/simple-progress-msg.xpl"/>-->
  <p:import href="http://transpect.io/xproc-util/remove-ns-decl-and-xml-base/xpl/remove-ns-decl-and-xml-base.xpl"/>
	<p:import href="http://transpect.io/xproc-util/file-uri/xpl/file-uri.xpl"/>
  <p:input port="source" primary="true" sequence="true">
    <p:empty/>
  </p:input>
  
  <p:option name="debug" select="'no'"/>
  <p:option name="debug-dir-uri" select="'debug'"/>
  <p:option name="status-dir-uri" select="'status?enabled=false'"/>
  
  <p:option name="interface-language" select="'en'"/>
  <p:option name="clades" select="''">
    <p:documentation>Optional parameter that expects a space-separated list of clades. Overwrite standard behaviour of parsing file names.</p:documentation>
  </p:option>
  <p:option name="file" required="true"/>
  <p:option name="pipeline" select="'unknown'"/>
  <p:option name="progress" select="'no'">
    <p:documentation>Whether to display progress information as text files in a certain directory</p:documentation>
  </p:option>
  <p:option name="progress-to-stdout" required="false" select="'no'">
    <p:documentation>Whether to write progress information to console</p:documentation>
  </p:option>
  <p:option name="determine-transpect-project-version" required="false" select="'no'">
    <p:documentation xmlns="http://www.w3.org/1999/xhtml">Whether an attempt should be made (currently by running <code>svn info --xml</code>)
    to determine the svn revision of the transpect project.</p:documentation>
  </p:option>
  
  <p:input port="conf">
    <p:document href="http://this.transpect.io/conf/transpect-conf.xml"/>
  </p:input>
  <p:input port="stylesheet">
    <p:documentation>The default path calculation stylesheet. Most probably you will want to define your own stylesheet for your project.
      This stylesheet will most probably import the default stylesheet.</p:documentation>
    <p:document href="../xsl/paths.xsl"/>
  </p:input>
  <p:input port="params" sequence="true">
    <p:documentation>Additional parameters for the path calculation stylesheet can be submitted over this port.</p:documentation>
    <p:empty/>
  </p:input>
  
  <p:output port="result" primary="true">
    <p:pipe port="result" step="try"/>  
  </p:output>
  <p:output port="report" primary="false" sequence="true">
    <p:pipe port="report" step="try"/>
  </p:output>

  <p:variable name="stylesheet-base-uri" select="base-uri(/*)">
    <p:pipe port="stylesheet" step="paths"/>
  </p:variable>
  
<!--  <p:try name="try">
    <p:output port="result" primary="true" pipe="result@group"/>
-->    
  <p:group name="try">
    <p:output port="result" primary="true" pipe="result@xslt"/>
    <p:output port="report" primary="false" sequence="true">
      <p:pipe port="result" step="svn-info"/>
    </p:output>

    <p:choose name="svn-info">
      <p:when test="$determine-transpect-project-version = 'yes'">
        <p:output port="result" primary="true"/>
        <p:try>
          <p:group>
            <p:os-exec command="env" args="svn info --xml">
              <p:with-input port="source">
                <p:empty/>
              </p:with-input>
            </p:os-exec>
            <p:filter select="/c:result/info"/>
          </p:group>
          <p:catch>
            <p:identity>
              <p:with-input port="source">
                <p:inline>
                  <info/>
                </p:inline>
              </p:with-input>
            </p:identity>
          </p:catch>
        </p:try>
      </p:when>
      <p:otherwise>
        <p:output port="result" primary="true"/>
        <p:identity>
          <p:with-input port="source">
            <p:inline>
              <info/>
            </p:inline>
          </p:with-input>
        </p:identity>
      </p:otherwise>
    </p:choose>

    <tr:file-uri name="file-uri">
      <p:with-option name="filename" select="$file"/>
    </tr:file-uri>

    <p:message select="'DDDDDDDDDDDDDDDDD', {serialize(/*)}"/>

    <p:sink/>

    <p:identity>
      <p:with-input port="source">
        <p:pipe port="conf" step="paths"/>
      </p:with-input>
    </p:identity>

    <p:choose name="stylesheet">
      <p:documentation xmlns="http://www.w3.org/1999/xhtml">> Load stylesheet file given in
        /tr:conf/@paths-xsl-uri if there is a more specific paths.xsl and(!) on the stylesheet port
        of step paths only waits the fallback. </p:documentation>
      <p:when test="doc-available(/tr:conf/@paths-xsl-uri) and
                      $stylesheet-base-uri = base-uri(doc('../xsl/paths.xsl'))">
        <p:output port="result" primary="true"/>
        <!--<cx:message message="paths.xsl: load from conf"/>-->
        <p:load name="import-paths-xsl">
          <p:with-option name="href" select="/tr:conf/@paths-xsl-uri"/>
        </p:load>
      </p:when>
      <p:otherwise>
        <p:output port="result" primary="true"/>
        <!--<cx:message message="paths.xsl: load from port"/>-->
        <p:identity>
          <p:with-input port="source">
            <p:pipe port="stylesheet" step="paths"/>
          </p:with-input>
        </p:identity>
      </p:otherwise>
    </p:choose>

    <p:sink/>
    <p:variable name="file-uri-result" select="/*">
      <p:pipe port="result" step="file-uri"/>
    </p:variable>
    <p:variable name="paths-map" select="map:merge((for $p in collection()//c:param
      return map { $p/@name/string() : $p/@value/string()}))" as="map(*)">
      <p:pipe port="params" step="paths"/>
    </p:variable>
    <p:xslt name="xslt">

      <p:with-option name="parameters" select="map:merge((
                                                        map {'interface-language': $interface-language,
                                                             'clades': $clades,
                                                             'pipeline': $pipeline,
                                                             'debug-dir-uri': $debug-dir-uri,
                                                             'status-dir-uri': $status-dir-uri,
                                                             'progress': $progress,
                                                             'progress-to-stdout': $progress-to-stdout,
                                                             'file': $file-uri-result/@local-href,
                                                             'cwd': $file-uri-result/@cwd },
                                                         $paths-map
                                                   ))"> </p:with-option>
      <p:with-input port="source">
        <p:pipe step="paths" port="conf"/>
        <p:pipe port="result" step="svn-info"/>
        <p:pipe port="params" step="paths"/>
      </p:with-input>
      <p:with-input port="stylesheet">
        <p:pipe step="stylesheet" port="result"/>
      </p:with-input>
    </p:xslt>

    <tr:store-debug pipeline-step="cascade/TODOpaths-xslt-result.txt">
      <p:with-option name="active" select="$debug"/>
      <p:with-option name="base-uri" select="$status-dir-uri"/>
    </tr:store-debug>

    <p:for-each>
      <p:with-input>
        <p:pipe port="secondary" step="xslt"/>
      </p:with-input>
      <tr:remove-ns-decl-and-xml-base/>
      <tr:store-debug>
        <p:with-option name="pipeline-step"
          select="replace(base-uri(), '^.+/(cascade/.+)\.xml$', '$1')"/>
        <p:with-option name="active" select="$debug"/>
        <p:with-option name="base-uri" select="$debug-dir-uri"/>
      </tr:store-debug>

    </p:for-each>

    <p:sink/>

  </p:group>
    <!--
    <p:catch name="catch">
      <p:output port="result" primary="true" pipe="result@empty-params"/>
      <p:output port="report" primary="false" sequence="true">
        <p:pipe port="result" step="propagate"/>
      </p:output>
      
      <!-\-<tr:propagate-caught-error name="propagate" msg-file="paths-error.txt" code="tr:PATH01" severity="warning">
        <p:with-option name="status-dir-uri" select="$status-dir-uri"/>
        <p:with-input port="source">
          <p:pipe port="error" step="catch"/>
        </p:with-input>
      </tr:propagate-caught-error>-\->
<!-\-      temporary-\->
      <tr:store-debug name="propagate" pipeline-step="cascade/paths-error.txt">
        <p:with-option name="active" select="$debug"/>
        <p:with-option name="base-uri" select="$debug-dir-uri"/>
      </tr:store-debug>
      
      <p:sink/>
      
      <p:identity name="empty-params">
        <p:with-input port="source">
          <p:inline>
            <c:param-set/>
          </p:inline>
        </p:with-input>
      </p:identity>
      
      <tr:store-debug  pipeline-step="cascade/TODOpaths-xslt-result11111111111111">
        <p:with-option name="active" select="$debug"/>
        <p:with-option name="base-uri" select="$debug-dir-uri"/>
      </tr:store-debug>
      
    </p:catch>-->
    
  <!--</p:try>-->
  
  <tr:remove-ns-decl-and-xml-base/>
  
  <tr:store-debug pipeline-step="cascade/paths">
    <p:with-option name="active" select="$debug" />
    <p:with-option name="base-uri" select="$debug-dir-uri" />
  </tr:store-debug>

  <p:sink/>
  
</p:declare-step>
